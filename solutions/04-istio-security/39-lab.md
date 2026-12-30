# 39｜Mesh 故障診斷：參考解答

**驗證狀態**：未驗證：本執行環境無 Kubernetes、Docker 或必要網路權限；以下為官方文件對照的實驗方案，實際結果須由學習者驗收。

## 參考解答與設計取捨

故障 manifest：
```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: broken
  namespace: mesh-lab
spec:
  parentRefs:
  - group: ""
    kind: Service
    name: echo
  rules:
  - matches:
    - path:
        type: PathPrefix
        value: /broken
    backendRefs:
    - name: missing-api
      port: 80
```
套用後執行 `kubectl -n mesh-lab exec client-a -- curl -v --max-time 5 http://echo/broken`，保留 DNS、TCP、HTTP 的輸出；確認 `kubectl -n mesh-lab get endpointslice -l kubernetes.io/service-name=echo` 有 Ready endpoint；`kubectl -n mesh-lab get httproute broken -o yaml` 預期 ResolvedRefs=False（或具體 controller 條件指出 backend 問題）。HTTP status 可能為 5xx，依 controller 行為；不能以固定 code 當唯一證據。修改 backend name=echo，等待 conditions 再測 `http://echo/broken`，刪除 httproute broken。比對 `istioctl ztunnel-config workloads`、`istioctl analyze -n mesh-lab` 與 Lab README 的 waypoint Pod/route 指令；路由表若未含條目也記錄，不能假設控制平面已下發。若沒有產生狀態，先查 waypoint Ready 與 Service label。

## 掌握程度檢查答案

1. API admission 通過不代表 controller 已實現。2. waypoint route/backend/policy。3. 不足，必須從原來源以原 Service/path 重現並驗證。
