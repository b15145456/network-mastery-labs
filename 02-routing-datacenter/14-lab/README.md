# Lab 14｜Routing：Longest Prefix Match 與 ECMP

## 學習目標
能對目的位址與 flow 預測 FIB 選路及等成本路徑行為；先備：CIDR、IPv4/IPv6。

環境：Python 3.12（只用標準函式庫）；不需 root。此模型是可觀察的控制或資料平面抽象，並不是完整網路設備模擬器。建議先做文末的掌握程度檢查。

## 學習教材
Routing 選路可分兩層：控制平面先為某個 prefix 選出候選路徑加入 FIB；資料平面對目的 IP 做 longest prefix match（LPM），由涵蓋目的且 prefix length 最長的項目優先，不能用較短 prefix 的較低 metric 推翻它。ECMP 在同一 prefix 的相同成本可存在多個 next hop，多數設備依封包 header 雜湊，在 flow 層級分攤以減少亂序；不保證均勻流量，成員故障也可能造成 flow 重新分派。實際 FIB 還會依 policy routing、VRF、平台雜湊演算法等不同。

獨立例：192.0.2.0/24 經 A cost 1；192.0.2.128/25 經 B/C cost 30。目的 192.0.2.200 仍選 B/C；192.0.2.100 選 A。對 B/C 採對 hash 結果取模，成員必須穩定排序，避免設定輸入次序造成流量改道。以字串表示五元組 flow，Python `zlib.crc32(flow.encode())` 可得跨執行穩定整數。不使用 Python 內建 `hash()`（預設可能跨程序變更）。

Python `ipaddress.ip_network(prefix)` 可解析 IPv4/IPv6，`ipaddress.ip_address(dst)` 解析目的，`dst in net` 判斷包含，`net.prefixlen` 提供長度。模型的 metric 假定是已選定同一來源與優先權的同一數字空間，而非任意跨協定比較。

## 實作任務
實作一個 FIB lookup 函式，輸入多筆 (prefix, next hop, metric) 與目的 IP、表示五元組的 flow 字串；輸出最佳 prefix、候選 next hops 和被選中的 next hop。無匹配時回傳明確的 unreachable。只接受同一協定、等權重 ECMP，成員依名稱排序且去重。

路由：0.0.0.0/0→D metric 1；10.0.0.0/8→A metric 2；10.1.0.0/16→B/C metric 20、另 X metric 30；2001:db8::/32→V metric 5。
驗收：
- 10.1.8.8 的候選只有 B/C；同 flow 重跑不變；將 FIB 輸入反向排序結果不變；測 100 個不同 flow，B、C 都至少被選一次。
- 10.2.0.1 選 A；203.0.113.5 選 D；2001:db8:1::1 選 V；2001:db9::1 unreachable。
- 刪掉 B 後，10.1.8.8 仍選 /16，僅走 C。
- 空路由表 unreachable。

## 掌握程度檢查
1. 為什麼 10.1.8.8 不走 metric 較低的 /8？
2. 兩條 ECMP 路徑是 1G，各有多少實際負載？能從 FIB 得知嗎？
3. 一個 ECMP member down 後，為何有可能不只原先走該 member 的 flow 被重新分派？

## 官方閱讀資源
- [RFC 1812：IPv4 router next-hop selection](https://www.rfc-editor.org/rfc/rfc1812.html#section-5.2.4.3)
- [RFC 2992：ECMP hash-based analysis](https://www.rfc-editor.org/rfc/rfc2992.html)
- [Linux `ip route` manual](https://man7.org/linux/man-pages/man8/ip-route.8.html)

[參考解答（完成後再看）](../../solutions/02-routing-datacenter/14-lab.md)
