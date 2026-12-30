# nftables、NAT 與 conntrack：驗證有狀態轉送

## 目標
能從 NAT tuple、conntrack state、forward chain counters 解釋允許與拒絕轉送。先備 [Lab 07](../07-lab/README.md)、TCP；60–90 分鐘。

## 教材
Forwarded packet 在 router 經 prerouting→routing→forward→postrouting。nftables filter chain 可比對 iifname、oifname、ip saddr、tcp dport、ct state 等。ct state established,related 可允許已建立流的回程及相關封包；不是 TCP SYN flag 的同義字。NAT 在 connection 第一次對應時建立 mapping，後續由 conntrack 保持及反向轉換；SNAT 改 source，DNAT 改 destination，masquerade 是依 output interface 位址的動態 SNAT。NAT 不等於防火牆。
語法：nft add table inet lab；nft 'add chain inet lab fwd { type filter hook forward priority filter; policy drop; }'；nft 'add rule inet lab fwd ct state established,related counter accept'；nft 'add rule inet lab fwd iifname "left" oifname "right" tcp dport 8080 counter accept'；nft add table ip natlab；nft 'add chain ip natlab post { type nat hook postrouting priority srcnat; }'；nft 'add rule ip natlab post oifname "right" snat to 198.51.100.1'。在 namespace 內以 ip netns exec NS nft ... 執行。nft list ruleset 查看 counters；conntrack -L 顯示 original/reply tuple（需 conntrack）。ip netns exec router sysctl -w net.ipv4.ip_forward=1 允許該 ns 轉送，不動 host。
例：client 192.0.2.5:52000→server 198.51.100.9:80，SNAT 成 198.51.100.1:52000（source port 可能改）。server reply 目標是 SNAT address，conntrack 轉回 client。若只加 SNAT 而 forward policy drop，新連線不過。State table 資源有限；避免僅憑 NAT 端點推斷原始來源。

## 任務
在一次性 VM root shell，建 f9c、f9r、f9s (veth 拓樸見 Lab 07)。client 192.0.2.2/24，router left 192.0.2.1/24/right 198.51.100.1/24，server 198.51.100.2/24。client default via .1；server 不設 client 網段路由。server 用 python3 -m http.server 8080 --bind 198.51.100.2。在 router ns 啟用 IPv4 forwarding、SNAT、forward default drop，僅允許 client→server TCP 8080 及 established/related。
驗收：client curl --max-time 3 -s http://198.51.100.2:8080/ 成功、server 日誌顯示 source 198.51.100.1、nft counters 非零；再暫時刪除/停用允許新連線的規則（新連線），應 timeout。比對 conntrack original/reply tuple；重做測試可換新 TCP connection，勿全域清空 host conntrack。需要 iproute2、nftables、conntrack、curl、Python3。清理流程所有規則只在 f9r，刪 ns 即清除；勿使用 host nft flush ruleset。

## 掌握檢查
1. SNAT 有 mapping 但 forward chain policy drop，為何還可能不通？
2. 只加單向新連線 allow rule 不允許 reply，能建立 TCP 連線嗎？

官方：[nftables NAT](https://wiki.nftables.org/wiki-nftables/index.php/Performing_Network_Address_Translation_(NAT))、[nftables man page](https://netfilter.org/projects/nftables/manpage.html)。
