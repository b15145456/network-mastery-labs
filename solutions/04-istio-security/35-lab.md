# 35｜Waypoint L7 授權：參考解答

**驗證狀態**：未驗證：本執行環境無 Kubernetes、Docker 或必要網路權限；以下為官方文件對照的實驗方案，實際結果須由學習者驗收。

## 參考解答與設計取捨

執行 `istioctl waypoint apply -n mesh-lab --name echo-waypoint --wait`，`kubectl -n mesh-lab label svc echo istio.io/use-waypoint=echo-waypoint`。套用：
```yaml
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata:
  name: echo-health
  namespace: mesh-lab
spec:
  targetRefs:
  - group: ""
    kind: Service
    name: echo
  action: ALLOW
  rules:
  - to:
    - operation:
        methods: ["GET"]
        paths: ["/health"]
```
`kubectl -n mesh-lab exec client-a -- curl --max-time 5 -sS -o /dev/null -w '%{http_code}\n' http://echo/health`；另外執行同樣的 curl 但加 `-X POST`，以及改路徑 `/admin`，預期得到 403（收斂後）；GET 200。查 Pod IP `kubectl -n mesh-lab get pods -l app=echo -o wide`，直接 curl IP:5678；是否繞過須看 waypoint 類型與其他 policy，不做安全保證。清除 `kubectl -n mesh-lab delete authorizationpolicy echo-health`。

## 掌握程度檢查答案

1. waypoint 的 L7 綁定用 targetRefs，而 selector 由 ztunnel 處理。2. 不一定。3. 不一定，須能終止/解密應用 TLS 才能解析 HTTP。
