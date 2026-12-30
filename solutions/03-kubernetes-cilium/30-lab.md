# Lab 30 參考解答

版本：Lab 22 基準，Hubble 同 Lab 26。Bash 語法及 YAML 靜態檢查；實際注入、RCA、修復未實機驗證。以下是預期結果，執行時須記錄真實結果。
已執行 Bash 語法檢查，並以 mock kubectl 實際跑過 starter 的 A/B/C/reset 四個分支；生成 YAML 以 PyYAML 6.0.3 解析並核對 DNS mode / CNP 分支，不代表真實故障已重現。

共同觀測，每次啟用案例後重新取位址：
```bash
SVC=$(kubectl -n lab30 get svc echo -o jsonpath='{.spec.clusterIP}')
PODIP=$(kubectl -n lab30 get pod server -o jsonpath='{.status.podIP}')
DNS=$(kubectl -n kube-system get service kube-dns -o jsonpath='{.spec.clusterIP}')
kubectl -n lab30 exec probe -- cat /etc/resolv.conf
kubectl -n lab30 exec probe -- dig +time=2 +tries=1 echo.lab30.svc.cluster.local
kubectl -n lab30 exec probe -- dig +time=2 +tries=1 "@$DNS" echo.lab30.svc.cluster.local
kubectl -n lab30 get endpointslices -o yaml
kubectl -n lab30 exec probe -- curl -sS --max-time 3 "http://$SVC:80/test"
kubectl -n lab30 exec probe -- curl -sS --max-time 3 "http://$PODIP:8080/test"
kubectl -n lab30 exec probe -- ip route get "$PODIP"
kubectl -n lab30 exec probe -- ip route
B=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=network-labs-worker2 -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec "$B" -c cilium-agent -- hubble observe --namespace lab30 --since 2m
kubectl -n lab30 get cnp -o yaml
```

|案例|DNS|Pod IP|路由|預期根因|
|---|---|---|---|---|
| A |成功|失敗|有| ingress policy 未允許 role=probe，Hubble 應有 policy denied |
| B |預設 resolver timeout；指定 CoreDNS 可成功|成功|有| dnsPolicy None、無法達到實驗 nameserver |
| C |成功|失敗|blackhole| probe namespace 裡 server Pod IP 的 /32 blackhole route |

A 最小修復是新增應有的來源權限，不刪除所有 policy。保留 ingress rule 並將 trusted 改為符合實際需求的 probe：
```bash
kubectl -n lab30 patch cnp incident --type=json -p='[{"op":"replace","path":"/spec/ingress/0/fromEndpoints/0/matchLabels/role","value":"probe"}]'
kubectl -n lab30 exec probe -- curl -sS --max-time 3 http://echo.lab30.svc.cluster.local/test
```
B 修復 probe 專屬的 DNS 配置。在此 Pod fixture 上 DNS policy 不可 inplace patch，僅重建 client：
```bash
kubectl -n lab30 delete pod probe
kubectl -n lab30 run probe --image=nicolaka/netshoot:v0.14 --labels=role=probe \
  --overrides='{"spec":{"nodeName":"network-labs-worker","dnsPolicy":"ClusterFirst"}}' --command -- sleep 86400
kubectl -n lab30 wait --for=condition=Ready pod/probe --timeout=180s
kubectl -n lab30 exec probe -- curl -sS --max-time 3 http://echo.lab30.svc.cluster.local/test
```
C 刪除唯一錯誤 route，保留其他 routing：
```bash
kubectl -n lab30 exec probe -- ip route del blackhole "$PODIP/32"
kubectl -n lab30 exec probe -- curl -sS --max-time 3 http://echo.lab30.svc.cluster.local/test
```

每個案例允許必要收斂時間；C 案例的 Service socket-LB 預期也因 backend route 失敗，若因 datapath 差異仍成功，直接 Pod IP 的故障與 blackhole 證據仍然成立，應如實記錄差異，不以假造符合矩陣的結果取代觀察。不能用「Hubble 無事件」直接斷言 routing 壞了；route lookup 明確顯示黑洞並修復有效才是直接證據。替代診斷可搭配 tcpdump node/pod 對照，但比先做有選擇性的實驗耗時。真實 production 應先保留證據、核對變更與權限並採低風險修復。

## 檢查答案
1. 比對 /etc/resolv.conf、使用指定 CoreDNS IP 的 dig；若正常而預設 resolver 失敗，優先查 client DNS config；若兩者均失敗，再驗證 CoreDNS endpoint/readiness、DNS port/policy 路徑。
2. 既可能是 route、CNI、policy、port listener；需 route lookup、policy verdict 或 TCP capture 進一步分類。
3. FORWARDED 只代表局部 datapath decision，原始 request 才驗證 DNS、轉送、policy 及 application response 的完整鏈路。
