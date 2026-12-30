# Lab 25 參考解答

版本：Lab 22 基準。YAML 靜態語法檢查；實際 policy enforcement 未驗證。
已執行 Bash 語法檢查；有 YAML 的範例亦已用 PyYAML 6.0.3 靜態解析，不代表 Kubernetes API schema 或網路行為已驗證。

```bash
make_fixture lab25
kubectl -n lab25 expose pod server --name=echo --port=80 --target-port=8080
kubectl -n lab25 run stranger --image=nicolaka/netshoot:v0.14 --labels=role=stranger --command -- sleep 86400
kubectl -n lab25 wait --for=condition=Ready pod/stranger --timeout=120s
check25() {
  for c in probe stranger; do
    for path in status secret; do
      echo "$c $path"
      kubectl -n lab25 exec "$c" -- curl -sS --max-time 3 -o /dev/null -w '%{http_code}\n' "http://echo/$path"
    done
  done
}
check25
kubectl -n lab25 apply -f - <<'YAML'
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata:
  name: echo-access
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
YAML
check25
kubectl -n lab25 apply -f - <<'YAML'
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata:
  name: echo-access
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
                path: "^/status$"
YAML
check25
kubectl -n lab25 exec stranger -- dig +short echo.lab25.svc.cluster.local
kubectl -n lab25 delete cnp echo-access
check25
kubectl delete namespace lab25
```

等待 policy 生效後再 check。預期 probe /secret 的 L7 deny 為 HTTP 403，stranger transport deny 為 curl 失敗（000）。DNS 仍可解析。CNP 的 endpointSelector 是 server 而非 Service，port 是實際 backend port。替代只用原生 NetworkPolicy 可跨 CNI 實作，但不能表達 HTTP path；也能用應用授權驗證使用者，且仍應保留 transport policy 的 defense in depth。常見錯誤是所有允許規則取交集的誤解，或把 path regex 寫成包含 /secret 的 wildcard。

## 檢查答案
1. 會。對同相容流量的 L4 allow 可能允許所有 L7 request；應審查所有匹配的規則，不能依賴一張更窄的 allow。
2. 無法直接看見加密中的 HTTP path，需明確的 TLS termination/interception 或在應用層處理。
3. ingress endpoint 觀察 server 實際目的 port 8080；Service port 80 經過轉換後未必存在於此 enforcement point。
