# Lab 43｜VPN 與 Tunnel MTU

**目標**：設計路由型 VPN 的流量選擇與 MTU 預算

**先備**：Lab 05、08。建議 45–90 分鐘；已能回答末尾問題且說明原因，可跳過。

## 學習教材

IPsec ESP 提供資料安全，IKEv2 負責協商 SA 等；WireGuard 建立以公鑰身分識別的加密 tunnel，AllowedIPs 兼具 outgoing peer 選擇與 incoming source 檢查。兩者仍需要底層可達性、正反向 route 與防火牆。Tunnel 額外 header 降低 inner MTU；實際 IPsec overhead 依 cipher、NAT-T、padding 等變化。WireGuard data message 在常見無 IPv4 options、UDP、IPv4 外層為 20+8+32=60 bytes（另有 padding；MTU 須按實作/路徑考慮）；IPv6 外層基本 header 40 bytes。獨立例：underlay MTU 1400、保守預留 80 bytes，先設 inner MTU ≤1320，再以 PMTUD 與實際測量確認。握手成功不表示 route/MTU 正確。

## 實作任務與驗收

兩站點 CIDR 10.10.0.0/24 與 10.20.0.0/24，underlay path MTU 1450；工程政策保留 80 bytes tunnel 預算。設計雙向 WireGuard AllowedIPs、各站到遠端 CIDR 的路由、IPv4 TCP MSS 上限，解釋外層 endpoint route 不得被 tunnel 吞掉。驗收：Python 檢查 inner MTU 與 MSS、兩個 CIDR 不重疊，能識別未允許來源 10.30.0.1。寫出握手可用但大封包失敗時的排查順序。不得在真實網路建立 tunnel。

## 掌握程度檢查

1. 為何 VPN 握手成功仍可能 ping 不通？
2. 改 IPv6 外層時，為何不能沿用 IPv4 的精確 overhead？
3. MTU 下修與 TCP MSS clamp 差異？

## 參考資料

[WireGuard cryptokey routing](https://www.wireguard.com/) · [RFC 7296](https://www.rfc-editor.org/rfc/rfc7296)

**驗證狀態**：已執行：Python 3.12.16 位址與 MTU 模型 assertions；實際 tunnel 未驗證。

[參考解答（完成後開啟）](../../solutions/05-enterprise/43-lab.md)
