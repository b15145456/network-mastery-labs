# 41｜Wi-Fi RF 容量與漫遊：參考解答

**驗證狀態**：已執行：Python 3.12.16 合成量測 assertions；實體 RF 與 roaming 未驗證。

## 參考解答與設計取捨

計算：
```python
def metrics(rssi, noise, dt, busy):
    assert 0 <= busy <= dt and dt > 0
    return rssi - noise, round(busy / dt * 100)
assert metrics(-48,-65,1000,830) == (17,83)
assert metrics(-64,-96,1000,250) == (32,25)
assert metrics(-80,-96,1000,200) == (16,20)
```
A 高 occupancy/低 SNR，疑似干擾或同頻競爭；用鄰居頻道分布、同時間 survey 與重傳區分。C occupancy 低但訊號弱，先驗證距離/遮蔽；用移動 client 對照。B 是合理候選，不是保證。寬頻前後重測 throughput、p95 latency、retry、channel utilization 與鄰近 AP；不要只測 PHY rate。

## 掌握程度檢查答案

1. 降 10dB。2. 共用 airtime，等待與重傳增多。3. 否，client 漫遊策略與安全認證/網路切換皆可能影響。
