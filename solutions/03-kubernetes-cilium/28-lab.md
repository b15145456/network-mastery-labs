# Lab 28 參考解答

版本：Lab 22 基準。YAML 靜態語法檢查；實際分配、回收與路由皆未實機驗證。
已執行 Bash 語法檢查；有 YAML 的範例亦已用 PyYAML 6.0.3 靜態解析，不代表 Kubernetes API schema 或網路行為已驗證。

```bash
make_fixture lab28
kubectl get ciliumloadbalancerippools
kubectl apply -f - <<'YAML'
apiVersion: cilium.io/v2
kind: CiliumLoadBalancerIPPool
metadata:
  name: lab28-pool
spec:
  blocks:
    - start: "192.0.2.64"
      stop: "192.0.2.65"
  serviceSelector:
    matchLabels:
      io.kubernetes.service.namespace: lab28
      exposure: lab
YAML
create28() {
  kubectl -n lab28 expose pod server --type=LoadBalancer --name="$1" --port=80 --target-port=8080
  kubectl -n lab28 label svc "$1" exposure=lab
}
create28 lb-a
create28 lb-b
kubectl -n lab28 get svc lb-a lb-b -w
# 看到兩個 EXTERNAL-IP 後 Ctrl-C
create28 lb-c
kubectl -n lab28 expose pod server --type=LoadBalancer --name=lb-outside --port=80 --target-port=8080
kubectl -n lab28 get svc -o wide
kubectl -n lab28 get svc lb-c lb-outside -o yaml
kubectl get ciliumloadbalancerippool lab28-pool -o yaml
kubectl -n lab28 delete svc lb-a
kubectl -n lab28 get svc lb-c lb-outside -w
# lb-c 有 EXTERNAL-IP 後 Ctrl-C
kubectl -n lab28 exec probe -- curl -sS --max-time 3 http://lb-b
kubectl delete namespace lab28
kubectl delete ciliumloadbalancerippool lab28-pool
```

等待 controller reconciliation；預期兩個地址用完後，lb-c 不滿足是資源耗盡，lb-outside 是 selector 不匹配；condition reason/message 實際以 controller 輸出為準。釋放地址後 lb-c 可取得。未啟用公告機制，服務內 ClusterIP 成功不代表外部可達。實務可使用多 pool 或保留容量、經歷 RBAC 限制的 namespace selector；同一 IP 共用需經過明確配置避免 port 衝突，不應直接讓 pool 重疊。常見錯誤：把 EXTERNAL-IP 當雲 LB 已建立、讓使用者自行控制可領取特權 IP 的 label。

## 檢查答案
1. 證明 IPAM 配置成功；未證明 routing/advertisement、上游轉送、防火牆或應用可達。
2. 可能重新分配影響 DNS、ACL、防火牆、外部 client cache 及連線，先讀 controller 警告並安排變更。
3. L2 公布需可達 broadcast domain，跨 router 需上游路由設計；BGP 可公布至 router 並利用路由政策，代價是 peering 和路由管理複雜度。
