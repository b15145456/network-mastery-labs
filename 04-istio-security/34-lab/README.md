# Lab 34｜L4 工作負載身分授權

**目標**：以 ServiceAccount 身分限制 L4 存取並區分失敗層級

**先備**：Lab 33。建議 45–90 分鐘；已能回答末尾問題且說明原因，可跳過。

## 學習教材

mTLS 建立可驗證來源身分，AuthorizationPolicy 決定是否允許。Istio 預設 trust domain cluster.local 時 principal 例如 cluster.local/ns/demo/sa/reader（不含 spiffe://）。L4 selector 以目的 workload label 綁定政策，source.principals 比來源 IP 更耐 Pod 變更。匹配目的 workload 的 ALLOW policy 存在後，未命中者預設不允許；DENY 優先於 ALLOW。獨立例：namespace audit 的 app=archive 只允許來源 principal cluster.local/ns/demo/sa/reader，可用 `security.istio.io/v1`、kind AuthorizationPolicy、spec.selector.matchLabels、action ALLOW、rules[].from[].source.principals。勿在 ztunnel selector policy 使用 HTTP method/path，這屬 L7。

## 實作任務與驗收

只允許 client-b 呼叫 echo，client-a 和 outsider 不得成功。政策不得阻擋其他非 echo workload。先檢查 Pod label 與 serviceAccountName。驗收三來源逐一 curl，記錄結果及政策 selector。刪除政策驗證復原。

## 掌握程度檢查

1. 未定義 ALLOW 時與定義一條 ALLOW 後的預設行為？
2. 同一 ServiceAccount 的不同 Pod 是否有相同身分？
3. 若從允許來源 IP 改到別的節點，principal 規則會如何？

## 參考資料

[AuthorizationPolicy](https://istio.io/latest/docs/reference/config/security/authorization-policy/)

**驗證狀態**：未驗證：本執行環境無 Kubernetes、Docker 或必要網路權限；以下為官方文件對照的實驗方案，實際結果須由學習者驗收。

[參考解答（完成後開啟）](../../solutions/04-istio-security/34-lab.md)
