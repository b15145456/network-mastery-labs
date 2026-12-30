# Lab 38｜Timeout、Retry 與 Circuit Breaker

**目標**：計算請求預算及避免 retry amplification

**先備**：Lab 03、36。建議 45–90 分鐘；已能回答末尾問題且說明原因，可跳過。

## 學習教材

Timeout 限制單次或整體延遲；retry 以額外工作換取暫時故障恢復；circuit breaker/連線池上限保護下游，outlier detection 則暫時移除異常端點。它們不是同一機制。重試非冪等寫操作可能造成重複副作用。獨立例：A→B 超時 500ms，B 每次向 C 嘗試 200ms；若 B 重試兩次，共三次，理論 600ms 超過 A 預算。用整體 deadline 限制，重試時預留傳輸與排隊。若 Gateway 和 client 各最多三次，最壞 downstream 嘗試可能 9 次。Istio sidecar VirtualService 的 http.timeout/retries.attempts(perTryTimeout) 與 DestinationRule trafficPolicy.connectionPool/outlierDetection 可表達相應約束；在 ambient 要依 waypoint 支援的 API 設定，勿混用 VirtualService 和 Gateway API。

## 實作任務與驗收

以純 Python 模擬 120ms latency 的暫時失敗服務：前兩次失敗、第三次成功。caller 總 deadline 250ms；每次完整嘗試需 120ms，不允許超過 deadline。對比無 deadline 的 3 次、受限重試結果。再比較兩層 retry 各 2 retries 的最壞放大倍數，與每層 20 個並行請求上限的意義。驗收：以 assertions 驗證嘗試數、耗時、成功/失敗與最壞倍數；提出一個安全 POST 策略。此 Lab 是確定性模型，不宣稱已驗證 Envoy 設定。

## 掌握程度檢查

1. Retry attempts=2 是兩次總請求嗎？
2. 上游先 timeout，是否代表下游已停止執行？
3. circuit breaker 為何有助避免 cascading failure？

## 參考資料

[Istio VirtualService](https://istio.io/latest/docs/reference/config/networking/virtual-service/) · [Circuit breaking](https://istio.io/latest/docs/tasks/traffic-management/circuit-breaking/)

**驗證狀態**：已執行：Python 3.12.16 離散模型 assertions；實際 Envoy 行為未驗證。

[參考解答（完成後開啟）](../../solutions/04-istio-security/38-lab.md)
