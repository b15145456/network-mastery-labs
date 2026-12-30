# Lab 41｜Wi-Fi RF 容量與漫遊

**目標**：以 RSSI、SNR 與 airtime 證據判斷無線瓶頸

**先備**：Lab 01、03。建議 45–90 分鐘；已能回答末尾問題且說明原因，可跳過。

## 學習教材

RSSI 是接收訊號功率（dBm），noise floor 也是 dBm；SNR dB = RSSI - noise floor。RSSI 強不代表低干擾。Airtime utilization 反映頻道佔用比例，PHY rate 不等於 TCP throughput；重傳消耗 airtime。802.11 同頻競爭、相鄰頻干擾與 hidden node 都可能讓 throughput 下降；加寬頻道提高峰值但降低可用非重疊頻道、增加干擾風險。漫遊主要由 client 決策，802.11k/v/r 分別改善鄰居資訊、轉移建議及快速 BSS transition（支援程度依 client）。獨立例：AP A -55 dBm noise -80 → 25 dB，airtime 89%；AP B -67/-95 → 28 dB，airtime 20%，B 雖 RSSI 較弱仍可能較佳。不可僅用固定 RSSI 門檻保證 roaming。

Linux 自有 Wi-Fi 介面可用 `iw dev IF link` 查連線、`iw dev IF survey dump`（driver 需支援）查頻道統計，busy/time 是累積計數，取同頻兩次差值算比例；用 iperf3 對自有 LAN server 測 throughput。不要主動干擾他人無線網路。

## 實作任務與驗收

分析以下虛構量測，依 SNR、busy 比率與 retry 區分問題並提出至少兩個可反證的假設：
| AP | RSSI dBm | Noise dBm | Δtime ms | Δbusy ms | Retry % |
|---|---:|---:|---:|---:|---:|
| A | -48 | -65 | 1000 | 830 | 24 |
| B | -64 | -96 | 1000 | 250 | 3 |
| C | -80 | -96 | 1000 | 200 | 30 |
寫一個簡短 Python 函數計算 SNR 與 busy ratio，對三組輸入自動檢查。最後說明如果換成更寬頻道，應收集何種證據。

## 掌握程度檢查

1. RSSI 相同但 noise 增加 10dB，SNR 如何改變？
2. 為何同頻兩台 AP 訊號很強反而可能慢？
3. 漫遊失敗必須是 AP 問題嗎？

## 參考資料

[Linux wireless iw](https://wireless.docs.kernel.org/en/latest/en/users/documentation/iw.html) · [Linux wireless](https://wireless.docs.kernel.org/)

**驗證狀態**：已執行：Python 3.12.16 合成量測 assertions；實體 RF 與 roaming 未驗證。

[參考解答（完成後開啟）](../../solutions/05-enterprise/41-lab.md)
