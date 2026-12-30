# Lab 19｜EVPN：MAC/VTEP 控制平面

## 學習目標
能用 EVPN route types 與 RT import 判斷遠端 MAC 轉送資訊及失效；先備：[Lab 16](../16-lab/README.md) BGP、[Lab 18](../18-lab/README.md) VXLAN。

環境：Python 3.12（只用標準函式庫）；不需 root。此模型是可觀察的控制或資料平面抽象，並不是完整網路設備模擬器。建議先做文末的掌握程度檢查。

## 學習教材
EVPN 使用 MP-BGP（l2vpn evpn）交換 Ethernet VPN 可達資訊；不同於 IPv4 unicast address family。VXLAN 是資料平面，EVPN 是控制平面。Type 2 MAC/IP Advertisement 可宣告 MAC（選擇性附 IP）及 remote VTEP next hop；Type 3 Inclusive Multicast Ethernet Tag（IMET）提供 BUM flooding 成員資訊；Type 5 IP Prefix Route 可用於 L3 prefix 可達，不取代每一種 MAC route。RD（Route Distinguisher）讓不同來源的 NLRI 可區分，RT（Route Target）是 extended community，控制哪些 virtual network 可匯入路由。VNI 是資料平面標識，RT 決定控制平面 membership；兩者需一致映射，不等同。控制平面已學到路由但 underlay 不可達、VNI 映射錯、kernel FDB 未安裝時仍可能黑洞。

獨立例：Leaf X export RT 65100:700、VNI 700；Leaf Y 的 VNI 700 import 同 RT，收到 type2 (MAC aa:bb:cc:00:00:01, VTEP 192.0.2.8) 可建立遠端 FDB 項。若 Leaf Z 僅 import 65100:701，即使 VNI 編號 700 也不應接受 X route。收到 X 的 type3 後 Y 可以把 X 的 VTEP 納入 BUM flood list。MAC mobility、多宿主、DF election 另有延伸機制，本 Lab 只用單一來源且無 mobility。

## 實作任務
模擬 Leaf A 的 EVPN RIB import 與資料平面所需 FDB、BUM remote VTEP 集合。A 的 VNI 10100、import RT 65000:10100。收到：
- B 的 type2，MAC 02:00:00:00:00:ba、RT 65000:10100、VTEP 192.0.2.2。
- B 的 type3，相同 RT/VTEP。
- C 的 type2，MAC 02:00:00:00:00:ca、RT 65000:10200、VTEP 192.0.2.3。
- C 的 type3，相同 C RT/VTEP。
假定遠端 VNI 映射一致，無重複 MAC。

驗收：
- A 的 FDB 只包含 ba→192.0.2.2；BUM 集合只有 192.0.2.2。
- 移除 B type2 後 FDB 為空，BUM 仍存在；移除 B type3 後 BUM 也空。
- RT 錯配的 C 永不可進入任一集合。
- 若 B VTEP 的 underlay 不可達，保留已接收的 control-plane route 證據，但資料平面回報 unusable。

### 實機補充：FRR EVPN 與 kernel FDB
環境同 [Lab 16](../16-lab/README.md)，另需 Linux bridge/VXLAN 支援。Leaf 使用 `ip link add br0 type bridge`、`ip link add vx0 type vxlan id ... local ... dev ... dstport 4789 nolearning`，將 access port 與 vx0 加入 br0；vx0 不設定 static remote，讓 EVPN type3 提供遠端 VTEP 資訊。FRR underlay 先互通，兩 Leaf iBGP 以可達的 data IP 建立 session，`no bgp default ipv4-unicast`，`address-family l2vpn evpn` 下 `neighbor IP activate` 與 `advertise-all-vni`。查 `show bgp l2vpn evpn route`、`show evpn vni`、`bridge fdb show`。

任務：兩台 leaf L1、L2（ASN 65000）直接 underlay 192.0.2.1/30、192.0.2.2/30，兩端 VNI 10100，各接一台 Linux host，inner IP 10.19.0.1/24 與 10.19.0.2/24。驗證 type3、雙端 host 送流量後看到 type2、remote MAC FDB 與 host ping。關掉 L2 的 BGP neighbor 或 underlay 後記錄 route/FDB/連接結果，不先假定 kernel 狀態清除時間。設備操作未在教材產生環境執行。

## 掌握程度檢查
1. 只收到 type3 而無 type2，可推論目的 MAC 已存在 FDB 嗎？
2. EVPN neighbor Established 但 VTEP underlay 不可達，能正常轉送嗎？如何分層診斷？
3. RD 不同而 RT 相同，能否作為不同租戶的隔離保證？

## 官方閱讀資源
- [RFC 7432：BGP MPLS-based EVPN，基礎 route types](https://www.rfc-editor.org/rfc/rfc7432.html)
- [RFC 8365：EVPN overlay with VXLAN](https://www.rfc-editor.org/rfc/rfc8365.html)
- [FRRouting 10.4 EVPN 與 Linux bridge/VXLAN](https://docs.frrouting.org/en/stable-10.4/evpn.html)

[參考解答（完成後再看）](../../solutions/02-routing-datacenter/19-lab.md)
