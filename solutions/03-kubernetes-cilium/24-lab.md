# Lab 24 參考解答

版本：Lab 22 基準。實際 BPF map、Cilium status 與封包未實機驗證。
已執行 Bash 語法檢查；有 YAML 的範例亦已用 PyYAML 6.0.3 靜態解析，不代表 Kubernetes API schema 或網路行為已驗證。

```bash
make_fixture lab24
kubectl -n lab24 expose pod server --name=app --port=80 --target-port=8080
kubectl -n kube-system get pods -l k8s-app=cilium -o wide
agent() {
  kubectl -n kube-system get pod -l k8s-app=cilium --field-selector "spec.nodeName=$1" -o jsonpath='{.items[0].metadata.name}'
}
A=$(agent network-labs-worker)
B=$(agent network-labs-worker2)
kubectl -n lab24 get pod -o wide
kubectl -n kube-system exec "$A" -c cilium-agent -- cilium-dbg endpoint list
kubectl -n kube-system exec "$B" -c cilium-agent -- cilium-dbg endpoint list
kubectl -n kube-system exec "$A" -c cilium-agent -- cilium-dbg status --verbose
kubectl -n kube-system get ds kube-proxy
kubectl -n lab24 get svc app
kubectl -n lab24 get endpointslices -o yaml
kubectl -n kube-system exec "$A" -c cilium-agent -- cilium-dbg service list
kubectl -n kube-system exec "$A" -c cilium-agent -- cilium-dbg bpf lb list
kubectl -n lab24 exec probe -- curl -sS --max-time 3 http://app
kubectl -n lab24 delete pod server
kubectl -n lab24 get endpointslices -o yaml
kubectl -n kube-system exec "$A" -c cilium-agent -- cilium-dbg bpf lb list
kubectl -n lab24 get svc app
kubectl delete namespace lab24
```

先以正確 frontend 與 backend 實際 IP 篩選輸出；status 應顯示 kube-proxy replacement enabled，且無 kube-proxy DaemonSet。刪除 server 後 Service API 仍保有 VIP，已刪除的 backend 應在收斂後不再是有效選擇；map 可能保留某些 metadata，依工具輸出判讀。替代方案：讀取 iptables/nftables 適用於 kube-proxy datapath；若切換為 eBPF 時，原有觀測方法不足。常見錯誤是讀錯 node 的 endpoint 或把暫態視為永久問題。

## 檢查答案
1. 不矛盾，endpoint list 主要列本地 endpoint，遠端 routing 與 identity 由其他資料結構管理。
2. 不行，socket-LB 可能先選取 backend。
3. 先檢查 agent API watch、status、logs、reconciliation；直接手改 BPF map 無法持續維護 API 一致性。
