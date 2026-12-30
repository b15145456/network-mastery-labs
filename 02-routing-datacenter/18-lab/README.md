# Lab 18｜VXLAN：VTEP 封裝與隔離

## 學習目標
能解讀 VXLAN VNI、outer/inner header 與 MTU 的關聯，並定位 overlay 問題；先備：Ethernet、IP、UDP、MTU。

環境：Python 3.12（只用標準函式庫）；不需 root。此模型是可觀察的控制或資料平面抽象，並不是完整網路設備模擬器。建議先做文末的掌握程度檢查。

## 學習教材
VXLAN 將 inner Ethernet frame 封裝為 UDP payload：8 bytes VXLAN header 接 inner frame。VNI 是 24-bit 整數；I flag 表示 VNI 有效，通用 VXLAN header 第一個 byte 是 0x08，reserved fields 預設 0。VTEP 封裝與解封裝，outer IP/UDP 在 underlay 路由，目的 UDP 預設 4789。VNI 分類租戶/邏輯 L2 segment，但 VNI 本身不是認證、加密或存取控管。VTEP 若無目的 MAC location 可以依 static flood list 轉送 BUM（broadcast/unknown-unicast/multicast），或使用 EVPN control plane，見 Lab 19。

獨立例：VNI 123=0x00007b，其 header 為 08 00 00 00 00 00 7b 00。若使用 IPv4 underlay（無 IP options、無 VLAN），inner IP packet 1500 bytes + inner Ethernet header 14 + VXLAN 8 + UDP 8 + outer IPv4 20 = 1550 bytes outer IP packet，underlay IP MTU 1500 只能接受 inner IP packet ≤1450。對 IPv6 outer IP 固定 header 為 40，則 ≤1430（無 extension headers）。注意實體 Ethernet frame 另有 outer Ethernet header，不算 IP MTU。超 MTU 可能 fragmentation 或 drop，需檢查 DF/PMTUD；jumbo frame 必須整段 path 一致。

Python `n.to_bytes(3,"big")` 與 `int.from_bytes(blob,"big")` 可做 VNI 編解碼，bytes 用 `bytes([...])` 組合。模型僅表示 header 與長度，沒有 frame checksum 或實際 UDP forwarding。

## 實作任務
實作 VXLAN header encoder/decoder、VNI 接收端匹配檢查，以及 MTU 計算。任務指定 VNI 5000、inner Ethernet frame 任意 bytes（最少 14 bytes）；outer IPv4 與 IPv6 的 path IP MTU=1500。
驗收：
- VNI 5000 編碼後 header 精確為 `08 00 00 00 00 13 88 00`，解碼後保留原 inner frame。
- VTEP 設定 5000 可接受，設定 5001 則拒絕；I flag 清除或不足 8+14 bytes 也拒絕。
- 24-bit 上限 16777215 可編解碼；超過或負數明確拒絕。
- IPv4 最大 inner IP MTU=1450；IPv6=1430。在本模型不允許額外 tag/options，inner IP 1500 確認會超出 underlay MTU。

### 實機補充：Linux VTEP
需隔離 Linux VM、有 root、iproute2、iputils-ping、tcpdump（選用）。使用兩個 network namespaces 模擬 VTEP，中間用 veth 建 underlay，兩端各建立 bridge，VXLAN 介面加入 bridge，讓 bridge IP 成為 inner endpoint。獨立命令例：`ip link add vx-demo type vxlan id 123 local 192.0.2.1 remote 192.0.2.2 dev ul0 dstport 4789`；`remote` 定義未知 MAC 的預設 remote VTEP，`ip link set vx-demo master br0` 將其加入 bridge。以 `ip -d link show`、`bridge fdb show`、`tcpdump -ni ul0 udp port 4789` 查證。

任務：underlay 192.0.2.1/30、192.0.2.2/30；inner bridge IP 10.18.0.1/24、10.18.0.2/24；VNI 5000，IPv4 underlay MTU 1500。需驗證 inner ping、outer UDP/4789 和 VNI；改一端 VNI 為 5001，inner ping 失敗但 underlay 仍通；恢復後又可通。設備操作未在教材產生環境執行。

## 掌握程度檢查
1. Underlay 只需看到 inner destination IP 即可路由 VXLAN frame 嗎？
2. outer IPv4 MTU 9000，無 options/VLAN 時 inner 最大 IP MTU 是多少？
3. 訊務同 VNI 無法 ping，應如何區分 underlay、VNI/mapping 與 MTU 問題？

## 官方閱讀資源
- [RFC 7348：VXLAN 封裝及 VTEP](https://www.rfc-editor.org/rfc/rfc7348.html)
- [Linux VXLAN 裝置文件](https://docs.kernel.org/networking/vxlan.html)

[參考解答（完成後再看）](../../solutions/02-routing-datacenter/18-lab.md)
