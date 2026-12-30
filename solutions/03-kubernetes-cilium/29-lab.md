# Lab 29 參考解答

版本：Lab 22 基準。未實機驗證 WireGuard、capture 或 kernel 支援，請以本機實際觀測填寫結果。
已執行 Bash 語法檢查；有 YAML 的範例亦已用 PyYAML 6.0.3 靜態解析，不代表 Kubernetes API schema 或網路行為已驗證。

```bash
make_fixture lab29
kubectl -n lab29 get pods -o wide
PODIP=$(kubectl -n lab29 get pod server -o jsonpath='{.status.podIP}')
kubectl -n lab29 exec probe -- curl -sS --max-time 3 "http://$PODIP:8080/baseline"
A=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=network-labs-worker -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec "$A" -c cilium-agent -- cilium-dbg status --verbose
kubectl delete namespace lab29
helm upgrade cilium cilium/cilium -n kube-system --version 1.20.6 --reuse-values \
  --set encryption.enabled=true --set encryption.type=wireguard
kubectl -n kube-system rollout status ds/cilium --timeout=300s
make_fixture lab29
A=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=network-labs-worker -o jsonpath='{.items[0].metadata.name}')
PODIP=$(kubectl -n lab29 get pod server -o jsonpath='{.status.podIP}')
kubectl -n kube-system exec "$A" -c cilium-agent -- cilium-dbg status --verbose
kubectl -n kube-system exec "$A" -c cilium-agent -- cilium-dbg debuginfo --output json | python3 -c 'import json,sys; print(json.dumps(json.load(sys.stdin).get("encryption"),indent=2))'
```

另一個 shell：
```bash
docker run --rm --network container:network-labs-worker nicolaka/netshoot:v0.14 timeout 15 tcpdump -nn -i eth0 'udp port 51871'
```
capture 運行時，原 shell：
```bash
for i in 1 2 3 4 5; do
  kubectl -n lab29 exec probe -- curl -sS --max-time 3 "http://$PODIP:8080/encrypted-$i"
done
kubectl -n kube-system exec "$A" -c cilium-agent -- cilium-dbg debuginfo --output json | python3 -c 'import json,sys; print(json.dumps(json.load(sys.stdin).get("encryption"),indent=2))'
kubectl delete namespace lab29
helm upgrade cilium cilium/cilium -n kube-system --version 1.20.6 --reuse-values --set encryption.enabled=false
kubectl -n kube-system rollout status ds/cilium --timeout=300s
```

預期 status Encryption: Wireguard，遠端 peer 可識別，UDP capture 與 request 相近，HTTP body 仍原正常格式。找不到 eth0 時以 netshoot `ip link` 確認 kind NIC；capture 的 timeout 結束碼 124 並非 network fault。peer/handshake 不必每個 HTTP request 更新，因為 session/key 可複用。單靠 UDP port capture 不能證明每個封包都已加密，須搭配 peer state/allowed IP、拓撲與 datapath，必要時再觀察 cilium_wg0 介面。TLS 方案能提供 application identity 與傳輸保護，但需 certificate rotation/termination 等工作；透明加密則不需應用修改，保護邊界不同。重要錯誤：誤把 authentication 當 encryption 或把 node peer key 當 application principal。

## 檢查答案
1. 否；同 node 不經跨 node underlay，應選跨 node 流量檢查。
2. 否；Cilium mutual authentication 是 out-of-band mTLS 握手，application payload 需要另設加密。
3. 檢查 WG 封裝額外開銷、route/Pod MTU、PMTUD、ICMP 被阻擋或 MSS 等條件，再定位丟包。
