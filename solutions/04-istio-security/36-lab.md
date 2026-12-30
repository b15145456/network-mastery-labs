# 36｜Gateway API 入口 TLS 與路由：參考解答

**驗證狀態**：未驗證：本執行環境無 Kubernetes、Docker 或必要網路權限；以下為官方文件對照的實驗方案，實際結果須由學習者驗收。

## 參考解答與設計取捨

在暫存目錄重做 Lab 31，名稱改為 api.example，取得 api.crt/key 與 ca.crt。執行 `kubectl -n mesh-lab create secret tls edge-cert --cert=api.crt --key=api.key`。套用：
```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: edge
  namespace: mesh-lab
spec:
  gatewayClassName: istio
  listeners:
  - name: https
    port: 443
    protocol: HTTPS
    hostname: api.example
    tls:
      mode: Terminate
      certificateRefs:
      - name: edge-cert
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: edge
  namespace: mesh-lab
spec:
  parentRefs:
  - name: edge
    sectionName: https
  hostnames: ["api.example"]
  rules:
  - matches:
    - path:
        type: PathPrefix
        value: /v1
    backendRefs:
    - name: echo
      port: 80
```
`kubectl -n mesh-lab wait --for=condition=Programmed gateway/edge --timeout=180s`；查看 `kubectl -n mesh-lab get httproute edge -o yaml`。查 Gateway Service 名稱（預設 edge-istio），`kubectl -n mesh-lab port-forward svc/edge-istio 8443:443`，另一終端 `curl --noproxy '*' --max-time 5 --cacert ca.crt --resolve api.example:8443:127.0.0.1 https://api.example:8443/v1`。改 /unknown、去 cacert，另以 `--resolve wrong.example:8443:127.0.0.1 https://wrong.example:8443/v1` 且保留 --cacert 觀察錯誤 hostname 的 TLS 握手/驗證拒絕（可能沒有相應 listener/filter chain）。若 Gateway Service 名異動，以 gateway-name label 查找。關閉 port-forward，執行 `kubectl -n mesh-lab delete gateway/edge httproute/edge secret/edge-cert`，並刪除本次專用暫存目錄。

## 掌握程度檢查答案

1. Host/path 沒命中或 route 未附掛。2. Route 不被接受，須查看 status；listener 的 allowedRoutes 可限制。3. -k 取消身分驗證，無法證明對端可信。
