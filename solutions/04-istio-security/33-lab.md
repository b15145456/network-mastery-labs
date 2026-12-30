# 33｜mTLS 強制與非網格流量：參考解答

**驗證狀態**：未驗證：本執行環境無 Kubernetes、Docker 或必要網路權限；以下為官方文件對照的實驗方案，實際結果須由學習者驗收。

## 參考解答與設計取捨

在兩端執行 `kubectl -n mesh-lab exec client-a -- curl -fsS --max-time 5 http://echo.mesh-lab.svc.cluster.local` 與 `kubectl -n plain-lab exec outsider -- curl -fsS --max-time 5 http://echo.mesh-lab.svc.cluster.local`。套用：
```yaml
apiVersion: security.istio.io/v1
kind: PeerAuthentication
metadata:
  name: require-mtls
  namespace: mesh-lab
spec:
  mtls:
    mode: STRICT
```
重新執行兩端 curl 並取得 `istioctl ztunnel-config certificates`，配合 `kubectl -n istio-system logs -l app=ztunnel --tail=100` 查看近期成功/拒絕連線；憑證清單僅說明代理持有憑證，不能單獨證明指定請求已加密；無法驗證時檢查是否真的入網、是否已收斂。不要硬編碼失敗一定是 403，L4 可能 reset/timeout。完成後 `kubectl -n mesh-lab delete peerauthentication require-mtls`。

## 掌握程度檢查答案

1. 加密發生在代理間。2. 不行，需 AuthorizationPolicy。3. 規則匹配工作負載實際埠（5678），不是虛擬 Service 80。
