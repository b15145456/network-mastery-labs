# MTU、MSS 與 PMTUD：診斷大小封包差異

## 目標
由 MTU 與 header 計算可通過的 payload，辨識 PMTUD black hole。先備 IP、TCP；45 分鐘。

## 教材
Link MTU 定義該 link 可送的 IP packet 大小（不包含 Ethernet header）。Path MTU 是沿途最小值。IPv4 無 options header 20 bytes、IPv6 無 extension header 40、TCP 基本 header 20、ICMP echo header 8。TCP MSS 代表 TCP payload 上限，不含 TCP/IP header，options 會進一步限制單包 payload。IPv4 router 遇到太大且 DF=1 時丟棄並回 ICMP Destination Unreachable fragmentation needed；IPv6 router 不分片，回 ICMPv6 Packet Too Big，來源調整。ICMP 錯誤被過濾會造成 PMTUD black hole；握手/小封包通，大資料卡住。IPv4 DF=0 可能分片但不應當作通用修復；封包 offload 可能令主機 capture 顯示比 link MTU 更大。
例：path MTU 1400，IPv4 echo payload 最大 1372；IPv4 TCP 基本 MSS 1360，IPv6 TCP 1340。IPv4 向目的執行 ping -M do -s N 時，N 指 echo payload，DF 避免中途分片；Linux ip link 顯示介面 MTU，但不足以得知整條路徑。
取捨：修復 ICMP、降低 tunnel MTU、或在合適位置調整 TCP MSS。僅 MSS clamping 解不掉 UDP/IPv6 等非 TCP black hole；沒有證據就調低 MTU 可能犧牲效能。

## 任務
模擬三段 path MTU [1500,1280,1450]，對 IPv4 DF echo payload 1200,1252,1253,1400，IPv6 echo payload 1200,1232,1233 逐一輸出 OK 或 TOO_BIG。再切換 ICMP feedback 開/關；超限且關閉時輸出 BLACK_HOLE。列兩種 IP 的 base TCP MSS。驗收：邊界恰等於 MTU 能通、+1 超限；只有超限且回饋關閉才 black hole。模型不用真的發送或取得特權。

## 掌握檢查
1. IPv6 path MTU 1280，TCP options 12 bytes 時最大 payload？
2. ping 小封包成功能否證明 path MTU 無問題？

官方：[RFC1191](https://www.rfc-editor.org/rfc/rfc1191)、[RFC8201](https://www.rfc-editor.org/rfc/rfc8201)、[RFC6691 MSS](https://www.rfc-editor.org/rfc/rfc6691)。
