# Linux policy routing：依來源選擇出口

## 目標
能以 RPDB 規則與各 routing table 解釋同目的不同來源的選路。先備 [Lab 02](../02-lab/README.md)、[Lab 07](../07-lab/README.md)；60 分鐘。

## 教材
Linux 先由 Routing Policy Database（RPDB）依優先值數字由小到大比對規則；匹配 source、fwmark、iif 等，查指定 table。查 table 內採 LPM，若查找無路由可繼續其他規則；特殊 unreachable 等結果例外。local、main、default 常見內建規則。不能只查 main table 就確定出口。以 ip rule show、ip route show table N、ip route get DEST from SRC 核對。
語法：ip -n NS rule add pref 100 from 192.0.2.1/32 table 100；ip -n NS route add SUBNET dev DEV table 100；ip -n NS route add default via GW dev DEV table 100；ip -n NS route get DEST from SRC。Gateway 必須可達於該路由表的 link。例：一張 table 100 有網段 10.1.0.0/24 和 default via 10.1.0.1；source 10.1.0.5 規則查 100，而其他來源用 main default。把 default 塞進 main 不會取代更早且已有結果的 source rule。Policy route 易產生非對稱路徑、reverse path filtering 或 stateful firewall 問題；ip route get 是 lookup 證據，不證明封包端到端通。

## 任務
一次性 VM root shell 建 f8 namespace；建兩個 up 的 dummy interface left/right，IP 192.0.2.10/24、198.51.100.10/24（可用 ip -n NS link add NAME type dummy）。main default via 192.0.2.1 dev left；table 100 有 198.51.100.0/24 via direct right 及 default via 198.51.100.1 dev right。
驗收：新增來源規則前，目的 203.0.113.8 兩種 source 都選 left；規則生效後 source 198.51.100.10 走 right，另一來源仍 left；移除規則後恢復。列 ip rule/route get 證據，清理 ns。只做 lookup，不 ping 虛構 gateway。不可修改宿主 routing，名稱若已被占用請更換。

## 掌握檢查
1. table 100 找不到目的時一定直接 drop 嗎？
2. 指定 source 查 route get 走 right 是否保證 response 回 right？

官方：[ip-rule](https://man7.org/linux/man-pages/man8/ip-rule.8.html)、[ip-route](https://man7.org/linux/man-pages/man8/ip-route.8.html)。
