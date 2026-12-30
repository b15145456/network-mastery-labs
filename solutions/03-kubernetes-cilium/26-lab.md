# Lab 26 參考解答

版本：Lab 22 基準，Hubble 隨 Cilium 1.20.6 chart。實際 flow/HTTP/deny 未驗證；以下為預期。
已執行 Bash 語法檢查；有 YAML 的範例亦已用 PyYAML 6.0.3 靜態解析，不代表 Kubernetes API schema 或網路行為已驗證。

啟用 Hubble 後：
```bash
make_fixture lab26
kubectl -n lab26 expose pod server --name=echo --port=80 --target-port=8080
kubectl -n lab26 run other --image=nicolaka/netshoot:v0.14 --labels=role=other --command -- sleep 86400
kubectl -n lab26 wait --for=condition=Ready pod/other --timeout=120s
kubectl -n lab26 apply -f - <<'YAML'
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata:
  name: ready-only
spec:
  endpointSelector:
    matchLabels:
      app: echo
  ingress:
    - fromEndpoints:
        - matchLabels:
            role: probe
      toPorts:
        - ports:
            - port: "8080"
              protocol: TCP
          rules:
            http:
              - method: GET
                path: "^/ready$"
YAML
kubectl -n lab26 exec probe -- curl -si --max-time 3 http://echo/ready
kubectl -n lab26 exec probe -- curl -si --max-time 3 http://echo/private
kubectl -n lab26 exec other -- curl -si --max-time 3 http://echo/ready
B=$(kubectl -n kube-system get pod -l k8s-app=cilium --field-selector spec.nodeName=network-labs-worker2 -o jsonpath='{.items[0].metadata.name}')
kubectl -n kube-system exec "$B" -c cilium-agent -- hubble observe --namespace lab26 --since 2m
kubectl -n kube-system exec "$B" -c cilium-agent -- hubble observe --pod lab26/server --protocol http --since 2m
kubectl -n kube-system exec "$B" -c cilium-agent -- hubble observe --verdict DROPPED --namespace lab26 --since 2m
kubectl delete namespace lab26
```

預期 /ready 為 200、/private 為 403 且存在 HTTP deny event、other 為 bounded timeout 或失敗及 Policy denied。若 B 看不到 drop，檢查 other 所在 node 並在相應 Agent 上查詢（命令同樣以 nodeName 篩選）；重發測試、縮窄觀測時間。不要把單一成功 FORWARDED 當成 HTTP transaction 成功。保留 Hubble 供後續 Lab 30 使用。

替代 Hubble Relay 可整合多 node（多一個元件需監管）；tcpdump 更適合封包細節與重傳分析，但沒有 Cilium identity 註記。常見錯誤：把應用 status code 當成唯一 policy 證據；查錯 node。

## 檢查答案
1. 否，只能證明該 observation point 放行。
2. 可能沒有 L7 proxy、協定不是 HTTP 或是未解密的 TLS；也可能查錯 node 或舊 event 被回收。
3. Relay 聚合各 node 尚可提供的觀測事件，不是預設完整持久化儲存系統。
