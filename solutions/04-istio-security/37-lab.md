# 37｜Waypoint 漸進流量分配：參考解答

**驗證狀態**：未驗證：本執行環境無 Kubernetes、Docker 或必要網路權限；以下為官方文件對照的實驗方案，實際結果須由學習者驗收。

## 參考解答與設計取捨

建 fixture（使用 args，不把 flag 當成 container command）：
```yaml
apiVersion: apps/v1
kind: Deployment
metadata:
  name: echo-v2
  namespace: mesh-lab
spec:
  replicas: 1
  selector:
    matchLabels:
      app: echo-v2
  template:
    metadata:
      labels:
        app: echo-v2
    spec:
      containers:
      - name: http-echo
        image: hashicorp/http-echo:1.0.0
        args: ["-text=v2"]
        ports:
        - containerPort: 5678
```
套用後 `kubectl -n mesh-lab expose deployment echo-v2 --port=80 --target-port=5678`，`kubectl -n mesh-lab rollout status deployment/echo-v2 --timeout=180s`。套用：
```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: echo-split
  namespace: mesh-lab
spec:
  parentRefs:
  - group: ""
    kind: Service
    name: echo
  rules:
  - backendRefs:
    - name: echo
      port: 80
      weight: 80
    - name: echo-v2
      port: 80
      weight: 20
```
先分別直接測 echo、echo-v2 確認回傳 v1、v2。查 route status（`kubectl -n mesh-lab get httproute echo-split -o yaml`）；`kubectl -n mesh-lab exec client-a -- sh -c 'for i in $(seq 1 100); do curl -fsS --max-time 5 http://echo || echo FAILURE; done' | sort | uniq -c`。重量改 100/0 後再測。若未分流，先驗 waypoint 及 route parent，而不是多加 retries。清除 `kubectl -n mesh-lab delete httproute echo-split` 及 echo-v2 的 deployment/service。

## 掌握程度檢查答案

1. 否，這是機率分配。2. 使用應用版本 header 或獨立可觀察指標。3. 沒經過 Service-parent route，證據無效。
