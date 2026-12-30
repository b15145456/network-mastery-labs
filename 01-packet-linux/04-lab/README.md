# UDP、DHCP、DNS：診斷端點啟動流程

## 目標
從 UDP transaction ID、端點、回應及狀態定位取得 IP 與名稱解析的故障階段。先備 transport ports；50 分鐘。

## 教材
UDP 保留 datagram 邊界，無內建握手、重傳、可靠性及順序。應用用 transaction ID、timeout、retry 配對請求。DHCPv4 常 client 68→server 67；初始 broadcast，DORA：DISCOVER→OFFER→REQUEST→ACK。REQUEST 選擇提供者及地址，ACK 確認 lease 設定（router、DNS 等），不證明 DNS 真可用。Client 需核對 xid 與 client identity；relay 可跨 subnet，更新租約與初始 DORA 不同。
DNS 通常用 UDP 53，也能用 TCP 53。DNS header ID 配對，另查端點、QR、question。RCODE=0 不保證有記錄；3=NXDOMAIN；TC=1 表示截斷，可改 TCP。Timeout 不等於 NXDOMAIN。
例：xid=22 的 DORA 成功後，向 DNS 發 id=20 查詢，回 id=19 不可視為成功；回 id=20,RCODE=3 表示 server 有回應，但名稱不存在。
Python UDP socket(AF_INET,SOCK_DGRAM)，bind(('127.0.0.1',0)) 使用 OS 發 port，sendto(payload,(host,port)) 與 recvfrom(size)（回資料及端點）。struct.pack('!HHHHHH',…) 可造 DNS header 的六個 big-endian uint16；unpack 反向解析。flags bit 0x8000=QR, 0x0200=TC，最低四 bits RCODE。本 Lab 只測 header，不是完整 DNS，勿對外發送。

## 任務
1. DISCOVER xid=44；OFFER xid=44 router=192.0.2.1 dns=192.0.2.53；REQUEST xid=44；ACK xid=45。在尚未取得 lease 前，判斷哪階段/哪項證據不能確立 lease，以及應繼續查什麼。
2. 兩個 localhost UDP sockets 互傳 toy 12-byte DNS header，query id=0x4321 flags=0 counts=0；responder 依序回 id=0x1234 flags=0x8000 與 id=0x4321 flags=0x8003，其餘欄位=0。client 忽略錯 ID 並輸出 RCODE=3。再做一次無回應情境（socket.settimeout）。
驗收：說明 lease 問題、忽略錯 ID、RCODE=3、timeout 的差別。

## 掌握檢查
1. DHCP ACK 正常，DNS timeout 可否認定 NXDOMAIN？
2. flags=0x8200，ID/來源符合，可以當完整答覆嗎？

官方：[RFC2131](https://www.rfc-editor.org/rfc/rfc2131)、[RFC1035](https://www.rfc-editor.org/rfc/rfc1035)、[RFC768](https://www.rfc-editor.org/rfc/rfc768)。
