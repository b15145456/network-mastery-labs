# 38｜Timeout、Retry 與 Circuit Breaker：參考解答

**驗證狀態**：已執行：Python 3.12.16 離散模型 assertions；實際 Envoy 行為未驗證。

## 參考解答與設計取捨

以離散時間建模：
```python
def call(deadline, attempts=3):
    used = 0
    for i in range(1, attempts + 1):
        if used + 120 > deadline:
            return i - 1, used, False
        used += 120
        if i == 3:
            return i, used, True
    return attempts, used, False
assert call(1000) == (3, 360, True)
assert call(250) == (2, 240, False)
assert (1 + 2) ** 2 == 9
```
實際 timeout 可能消耗剩餘 deadline，本模型選擇不啟動不能完成的工作。並行限制不等同時間預算；飽和後拒絕或限量排隊。POST 使用 idempotency key 加伺服器去重，或禁止自動重試；最好單一層負責重試，加 jitter/backoff 與 retry budget。

## 掌握程度檢查答案

1. 否，Istio attempts 表示重試次數。2. 不一定，須可取消且下游遵守 deadline。3. 限制並行/待處理工作、防止資源耗盡。
