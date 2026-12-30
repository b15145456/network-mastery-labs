# Lab 42｜802.1X、RADIUS 與 NAC

**目標**：由認證、授權與資料平面紀錄定位 VLAN 切換故障

**先備**：Lab 04、41。建議 45–90 分鐘；已能回答末尾問題且說明原因，可跳過。

## 學習教材

802.1X 涉及 supplicant、authenticator（例如 switch/AP）、authentication server；EAPOL 在本地二層，RADIUS 為 NAS 與伺服器之間的 AAA 封包。Access-Request/Challenge/Accept/Reject 決定認證與授權結果；Access-Accept 不保證 NAS 已成功套用 VLAN。常見動態 VLAN 使用 Tunnel-Type=VLAN(13)、Tunnel-Medium-Type=IEEE-802(6)、Tunnel-Private-Group-ID=VLAN 識別值（設備支援需確認）。MAB 用 MAC 識別，安全強度不同於 EAP-TLS；CoA/Disconnect 可要求更新授權，但 ACK 不等於 client 已獲新 IP。Accounting 把使用狀態回報給 AAA，和 Access-Accept 不同。獨立例：RADIUS Accept VLAN 30，switch 已套用 VLAN 30，但 DHCP scope 未設，問題在位址取得而非 shared secret。觀察點：EAP 交換、RADIUS result/attributes、NAS VLAN 狀態、DHCP DORA、閘道 ARP 與 DNS。只使用虛構記錄。

## 實作任務與驗收

事件：EAP Success；RADIUS Access-Accept 帶 VLAN=40（完整 tunnel attributes）；NAS 記錄 client VLAN=40；舊位址 192.0.2.25 仍保留；在 VLAN 40 只見 DHCP Discover，無 Offer。另一 client 使用 VLAN 70，RADIUS Access-Reject，沒有 DHCP。分開診斷兩個故障；畫出事件鏈與缺失觀測點，提出最小修復及驗收。再寫簡單判斷器對兩案例輸出「認證拒絕」與「DHCP/轉送待驗證」；增加一筆 Accept 但 NAS VLAN 不符的測試。不得假定 RADIUS Accept 代表所有階段成功。

## 掌握程度檢查

1. Access-Accept 與 EAP Success 是否足以證明連網？
2. CoA ACK 後仍留舊 IP，還要查什麼？
3. 為何 MAB 不是 EAP-TLS 的等價替代？

## 參考資料

[RFC 2865](https://www.rfc-editor.org/rfc/rfc2865) · [RFC 3580](https://www.rfc-editor.org/rfc/rfc3580) · [RFC 5176](https://www.rfc-editor.org/rfc/rfc5176)

**驗證狀態**：已執行：Python 3.12.16 合成事件分類 assertions；實際 AP/NAS/RADIUS 未驗證。

[參考解答（完成後開啟）](../../solutions/05-enterprise/42-lab.md)
