# Lab 22 參考解答

目標版本：kind v0.30.0 / Kubernetes 1.34.0 / Cilium 1.20.6。靜態 YAML 語法檢查；叢集、DNS、HTTP 結果皆未實機驗證。以下為預期操作與行為，請以實際輸出為證據。
已執行 Bash 語法檢查及 YAML 解析，並以本機 Python 3.12.16（loopback、動態 port）驗證 HTTP fixture 回傳 path；不是 Pod 內的實機驗證。

依 [Lab 22](../../03-kubernetes-cilium/22-lab/README.md) 建立 fixture。

```bash
kubectl -n lab22 expose pod server --name=catalog --port=81 --target-port=8080
kubectl -n lab22 apply -f - <<'YAML'
apiVersion: v1
kind: Service
metadata:
  name: catalog-peers
spec:
  clusterIP: None
  selector:
    app: echo
  ports:
    - port: 8080
      targetPort: 8080
YAML
kubectl -n lab22 get svc
kubectl -n lab22 get endpointslices -o yaml
PODIP=$(kubectl -n lab22 get pod server -o jsonpath='{.status.podIP}')
kubectl -n lab22 exec probe -- dig +short catalog.lab22.svc.cluster.local
kubectl -n lab22 exec probe -- dig +short catalog-peers.lab22.svc.cluster.local
kubectl -n lab22 exec probe -- curl -sS --max-time 3 http://catalog:81/test
kubectl -n lab22 exec probe -- curl -sS --max-time 3 "http://$PODIP:8080/test"
kubectl -n lab22 patch svc catalog --type=json -p='[{"op":"replace","path":"/spec/selector","value":{"app":"missing"}}]'
kubectl -n lab22 get endpointslices -o yaml
kubectl -n lab22 exec probe -- dig +short catalog.lab22.svc.cluster.local
kubectl -n lab22 exec probe -- curl -sS --max-time 3 http://catalog:81/test
kubectl -n lab22 exec probe -- curl -sS --max-time 3 http://catalog-peers:8080/test
kubectl -n lab22 patch svc catalog --type=json -p='[{"op":"replace","path":"/spec/selector","value":{"app":"echo"}}]'
kubectl -n lab22 exec probe -- curl -sS --max-time 3 http://catalog:81/test
kubectl delete namespace lab22
```

等 EndpointSlice 收斂後重測。空 backend 的 curl 可能 timeout 或立即失敗；不限定精確錯誤字串。普通 DNS 解析預期不受 selector 影響。採 Service 保留穩定 DNS，而用 headless 讓 client 探索個別 Pod。替代方案是手動管理無 selector Service 的 EndpointSlice，但須自行維護 consistency。常見錯誤：把 targetPort 當 DNS 或 Service port、用 Pod phase 取代 readiness 判斷、以 timeout 當 DNS 故障證據。

## 檢查答案
1. 只改 port 不改 ClusterIP/A record；應用 endpoint 不變，改用 82 連 Service；8080 仍是 Pod port。
2. 查 EndpointSlice IP/ready condition/port，從 client 直接連同一 backend（若政策允許），對照 HTTP 回應和 Service datapath。直接連成功但 Service 失敗優先檢查 selector/port/datapath；兩者都失敗再檢查 Pod listener、路由與 policy。
3. 不保證。DNS cache、resolver 排序、client connection reuse 及選擇策略會主導分布。
