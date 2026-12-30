# IPv4、IPv6 與下一跳：由前綴找路徑

## 目標
能辨識目的 IP 的 route 最長前綴匹配（LPM）及應解析的下一跳。先備 [Lab 01](../01-lab/README.md)；45 分鐘。

## 教材
CIDR /n 表示前 n bits 為 prefix；路由選最長匹配，才比較同長路由的 metric（本 Lab 無同長）。Default /0 匹配所有位址。Direct route 的下一跳是目的；gateway route 則解析 gateway。IPv6 同鏈路鄰居解析為 ICMPv6 ND（NS/NA），不是 ARP。IPv6 link-local 位址（如 fe80::1）要搭配 interface，因可同時出現在多鏈路。無路由就是 unreachable，不應對外部任意 IP 送 ARP。
例：198.51.100.0/24 via 192.0.2.1 與 198.51.100.128/25 via 192.0.2.2，目的 .200 選 /25，ARP 查 .2。IPv6 2001:db8:99::/64 dev eth1，目的 2001:db8:99::ab 直接 ND。
Python ipaddress.ip_address、ip_network 用 addr in net 比對；先確認 version 相同，prefixlen 取得長度。錯 mask 導致 on-link 誤判；link-local gateway 少 interface 有歧義；default route 掩蓋漏掉較精確路由。實際 Linux policy 路由見 [Lab 08](../08-lab/README.md)。

## 任務
寫路徑預測器，回傳選中 prefix length、interface、下一跳與解析協定。
| Prefix | Interface | Gateway |
|---|---|---|
|192.0.2.0/24|eth0|direct|
|198.51.100.0/24|eth0|192.0.2.1|
|198.51.100.64/26|eth0|192.0.2.2|
|0.0.0.0/0|eth0|192.0.2.254|
|2001:db8:1::/64|eth1|direct|
|2001:db8:2::/48|eth1|fe80::2|

依序查 192.0.2.5、198.51.100.65、198.51.100.180、203.0.113.3、2001:db8:1::a、2001:db8:2::5、2001:db8:3::5；驗收前綴依序 /24,/26,/24,/0,/64,/48,unreachable；列出下一跳及 ARP/ND，反轉路由列順序結果不變。

## 掌握檢查
1. /0 metric 很低，會優先於 /24 嗎？
2. 目的為遠端 IPv6，為何通常對 router 而非最終目的做 ND？

官方：[RFC 4632](https://www.rfc-editor.org/rfc/rfc4632)、[RFC 4861](https://www.rfc-editor.org/rfc/rfc4861)。
