# Ethernet、ARP 與 VLAN：追蹤二層轉送

## 目標
依 ingress port、VLAN 與 FDB 預測 frame 轉送範圍，區別 ARP 與 MAC learning。先備：IP 與 MAC 位址；45 分鐘。

## 教材
Switch 從收到 frame 的 source MAC 學習位置，按 destination MAC 查 FDB（forwarding database）；VLAN-aware lookup key 為 VLAN + MAC。已知單播只送該埠；未知單播或廣播會在同 VLAN flood 至其他符合資格的埠，不回送 ingress。Access port 依 PVID 將無 tag frame 分類；trunk 可攜帶多 VLAN，但 tag 不能取代 membership 檢查。
ARP 解析 IPv4 下一跳 IP 至 MAC，request 通常廣播，reply 通常單播。ARP cache 是主機的 IP→MAC；FDB 是 switch 的 MAC→port。跨 subnet 要解析 gateway 的 MAC，而不是遠端主機。

例：VLAN 7 有 p1,p2,p3，VLAN 8 有 p3,p4。p1 收到來源 X、未知目的 Y，先學 (7,X)→p1，再 flood p2,p3；Y 從 p3 回應後，X 下一次送 Y 只走 p3。VLAN 8 若也出現 X，會另成一筆 FDB。MAC 老化、拓樸改變可能重新 flood；錯誤 PVID 或 trunk 沒允許 VLAN 會讓特定 VLAN 失聯，增加 route 不一定有用。本模型略去 STP 與 snooping。

## 任務
做 trace 模型：VLAN 10 有 a,b,t；VLAN 20 有 c,d,t。t 是 trunk。輸入 (VLAN, ingress, src, dst) 表示已分類的 frame；非法 ingress 拒絕且不可學習。* 代表廣播。
依序處理 (10,a,M1,*)、(10,b,M2,M1)、(10,a,M1,M2)、(20,c,M1,*)、(20,t,M3,M1)、(20,a,M9,*)。
驗收：列每次 egress（排序）、拒絕最後一個、最後 FDB 保留 VLAN 10/20 的 M1 各自位置。描述第一組若為 ARP request/reply，cache 與 FDB 各記什麼。不需真實發包。

## 掌握檢查
1. 清除主機 ARP cache，但 switch 仍知道兩端 MAC；ARP request 是否仍廣播？
2. 只有 VLAN 20 不被 trunk 允許時，增加 IPv4 static route 能修復嗎？

官方：[RFC 826](https://www.rfc-editor.org/rfc/rfc826)、[Linux bridge](https://docs.kernel.org/networking/bridge.html)。
