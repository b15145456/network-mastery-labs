# 34｜L4 工作負載身分授權：參考解答

**驗證狀態**：未驗證：本執行環境無 Kubernetes、Docker 或必要網路權限；以下為官方文件對照的實驗方案，實際結果須由學習者驗收。

## 參考解答與設計取捨

先 `kubectl -n mesh-lab get pods --show-labels`，確認 deployment 的 app=echo。套用：
```yaml
apiVersion: security.istio.io/v1
kind: AuthorizationPolicy
metadata:
  name: echo-only-b
  namespace: mesh-lab
spec:
  selector:
    matchLabels:
      app: echo
  action: ALLOW
  rules:
  - from:
    - source:
        principals: ["cluster.local/ns/mesh-lab/sa/client-b"]
```
三來源執行 Lab 33 curl；只有 b 成功。若使用不同 trust domain，須調整對應 principal。L4 拒絕不保證 HTTP 403。刪除 `kubectl -n mesh-lab delete authorizationpolicy echo-only-b`。

## 掌握程度檢查答案

1. 沒有匹配 ALLOW 政策時預設允許（其他 DENY 等仍可能限制）；有則須命中。2. 同 namespace/SA/trust domain 相同。3. IP 改變不改身分。
