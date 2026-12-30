# Lab 23 參考解答

版本：Lab 22 基準。叢集/轉送/來源位址未實機驗證，以下是預期觀察。
已執行 Bash 語法檢查；有 YAML 的範例亦已用 PyYAML 6.0.3 靜態解析，不代表 Kubernetes API schema 或網路行為已驗證。

```bash
make_fixture lab23
kubectl -n lab23 apply -f - <<'YAML'
apiVersion: v1
kind: Service
metadata:
  name: echo
spec:
  type: NodePort
  externalTrafficPolicy: Cluster
  selector:
    app: echo
  ports:
    - port: 80
      targetPort: 8080
      nodePort: 30081
YAML
A=$(docker inspect network-labs-worker --format '{{(index .NetworkSettings.Networks "kind").IPAddress}}')
B=$(docker inspect network-labs-worker2 --format '{{(index .NetworkSettings.Networks "kind").IPAddress}}')
docker run --rm --network kind nicolaka/netshoot:v0.14 sh -c "ip -4 address; curl -sS --max-time 3 http://$A:30081/client; curl -sS --max-time 3 http://$B:30081/client"
kubectl -n lab23 patch svc echo --type=merge -p='{"spec":{"externalTrafficPolicy":"Local"}}'
docker run --rm --network kind nicolaka/netshoot:v0.14 sh -c "ip -4 address; curl -sS --max-time 3 http://$A:30081/client; curl -sS --max-time 3 http://$B:30081/client"
kubectl -n lab23 exec probe -- curl -sS --max-time 3 http://echo/client
kubectl delete namespace lab23
```

每次先等 Service 更新收斂再重試。Cluster policy 的 A 與 B 都能通；跨節點 A 可能見到入口 node IP。本實驗 Cilium default SNAT mode 下，Local 的 B 應見外部 container IP 而 A 不通。兩次 docker run 的 client IP 可能不同，務必與同次 ip address 比較。若 Cluster 的實際來源不同，確認 `cilium-dbg status --verbose`、Service LB mode 與 datapath，勿自行改寫觀察值。

若需要入口拓撲增加多副本以配合 Local，代價是副本分布與 LB health check 管理；Cluster 通常適合 node 間轉送，DSR 可改善保留來源與回程路徑但要求底層網路條件。常見錯誤為由 Pod 內部測 NodePort 當作外部測試或忽略拓撲。 

## 檢查答案
1. 輪到無本地 backend 的 node 時請求失敗；應安排副本或由健康檢查過濾入口。
2. 新 Pod ready 且出現在 EndpointSlice 後，該 worker 開始能轉送本地 backend。
3. Client 在不同來源拓撲，轉送路徑、policy（內部 vs 外部）與可能 SNAT 不同，不能當作等價證據。
