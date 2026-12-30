# TCP：由序號與 ACK 診斷重傳

## 目標
能從 TCP trace 解讀狀態、byte range、累積 ACK、流控與重傳證據。先備 IP 路由；45 分鐘。

## 教材
TCP 是有序 byte stream。SYN/FIN 各消耗一個 sequence number，純 ACK 不消耗。seq=800 len=30 代表 bytes 800–829，收到連續資料後 ACK=830（下一期待 byte）。ACK 累積；後面資料先到，缺口補上前 ACK 可能不變。相同範圍重複出現可能是重傳，也要排除捕獲重複或網路複製。重傳可由 timeout 或 loss recovery 觸發。Advertised receive window（rwnd）限制接收容量；congestion window（cwnd）限制網路中的未確認資料，取較嚴格限制。零 rwnd 的 persist 探測與 congestion loss 不同。
例：SYN seq=20 對端 ACK=21。seq=21 len=10 後，seq=41 len=10 先到，ACK 仍 31；收到 seq=31 len=10 且後方已緩存時 ACK=51。略去 SACK、window scaling、32-bit wrap。重傳未必是 server 故障；ss -tin 顯示本機 TCP 狀態及統計，pcap 記載線上事件，兩者應相互驗證。

## 任務
假設接收端緩存亂序資料，分析：
|方向|Flags|Seq|Ack|len|server rwnd|
|---|---|---:|---:|---:|---:|
|C→S|SYN|100|-|0|-|
|S→C|SYN,ACK|700|101|0|300|
|C→S|ACK|101|701|0|-|
|C→S|ACK|101|701|100|-|
|S→C|ACK|701|201|0|200|
|C→S|ACK|301|701|100|-|
|S→C|ACK|701|?|0|200|
|C→S|ACK|201|701|100|-|
|S→C|ACK|701|?|0|0|

填兩個 ACK、缺的 byte 範圍、零 window 為何不能持續送普通新 payload。同範圍後來再次出現，說明需排除一個其他可能原因。
另在 Linux 用 Python 建 localhost TCP listener/client，保持連線時執行 ss -tin 觀察 ESTAB；close 後確認不再 ESTAB。用 Python socket、bind(('127.0.0.1',0)) 讓 OS 選 port，getsockname() 取得，listen/connect/accept 建立連線。

## 掌握檢查
1. 收 seq=1001 len=30，但仍缺 991..1000，ACK 為何？
2. rwnd 充足但 cwnd 小，可直接填滿 rwnd 嗎？

官方：[RFC 9293](https://www.rfc-editor.org/rfc/rfc9293)、[RFC 5681](https://www.rfc-editor.org/rfc/rfc5681)。
