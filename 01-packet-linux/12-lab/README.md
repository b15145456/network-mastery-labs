# Packet capture 與 RCA：證據導向定位故障

## 目標
以 TCP handshake、HTTP response 與 capture 範圍區分無 listener 與應用拒絕。先備 [Lab 03](../03-lab/README.md)、[Lab 06](../06-lab/README.md)；60 分鐘。

## 教材
RCA 先記使用者症狀、時間、五元組與重現條件，再提出可區分假設的證據。SYN→RST 常表示 TCP 主動拒絕（無 listener 或 firewall reject），不能僅靠 RST 斷言程序不存在；SYN 重複無回應可能為 drop、route 或 capture 位置；SYN/SYN-ACK/ACK 完成加 HTTP 403 說明 TCP 可建立、應用回拒絕（也可能 proxy）。在兩端抓包、ss 看 listen、檢查服務 log，可縮小根因。
tcpdump -i lo -nn -s 0 -w /tmp/lab.pcap 'tcp port 18080'：-nn 不查名稱/port service，-s 0 捕獲完整 frame，-w 保存 pcap。tcpdump -nn -r FILE 'tcp port 18080' 離線分析。以 flags [S] SYN、[S.] SYN/ACK、[R.] RST、[.] ACK 判讀。-A 顯示一般明文 HTTP，不適用加密內容；真實環境 capture 可能含敏感資訊，僅在授權流量抓取。Offload/capture drop 影響觀測，不要把沒看到視為沒發生。
例：使用者 127.0.0.1:18181 timeout，僅 server log 空白不能證明沒收到 SYN，還需雙端 trace。若 trace 已見 HTTP 500，就先查應用而非任意重設 route。

## 任務
在一次性 Linux VM 選未使用的 loopback port（建議 18812）。啟動 tcpdump 抓該 port。第一輪確認無 listener（ss -ltn），以 curl --noproxy '*' --max-time 3 連線；第二輪啟動 Python http.server 自訂 handler（BaseHTTPRequestHandler.do_GET 與 send_response(403), end_headers()），同 port 重試。停止 capture（SIGINT 讓 pcap flush），讀 tcpdump -nn -r FILE 及 -A，列時間、五元組、flags、HTTP status，並對照 ss/log。
驗收：第一輪呈現 SYN/RST 與 connect failure；第二輪完整握手、HTTP 403；寫各自假設、證據、排除項與一項修復方向。抓包需 tcpdump/CAP_NET_RAW 或 root，僅抓自己 loopback port。無抓包權限時照樣可做 socket/connect+HTTP 觀察，但不得宣稱已完成 pcap 驗收。結束殺自己 server、刪 pcap。勿公開 pcap（即使本例為合成流量）。

## 掌握檢查
1. 單端 capture 只見反覆 SYN，能直接認定目的 firewall drop 嗎？
2. HTTP 403 可證明網路完全沒有問題嗎？

官方：[tcpdump man page](https://www.tcpdump.org/manpages/tcpdump.1.html)、[RFC9293](https://www.rfc-editor.org/rfc/rfc9293)、[RFC9110](https://www.rfc-editor.org/rfc/rfc9110)。
