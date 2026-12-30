# Lab 15｜OSPF：Link-state 與收斂

## 學習目標
能藉由 LSDB/路由狀態及故障後的路徑變化證明 OSPF 收斂；先備：[Lab 13](../13-lab/README.md) 的圖路徑概念及 [Lab 14](../14-lab/README.md) 的 FIB、metric。

環境：Python 3.12（只用標準函式庫）；不需 root。此模型是可觀察的控制或資料平面抽象，並不是完整網路設備模擬器。建議先做文末的掌握程度檢查。

## 學習教材
OSPF 是 IGP。鄰居透過 Hello、area、timers 等條件建立鄰接；不是所有鄰居關係必須 Full，例如廣播多點網路的 DROther 之間常停在 2-Way。本 Lab 使用 point-to-point。router-link LSA 描述本地 link/cost，在 area 內泛洪；同一 area 的路由器在收斂後有一致的有效 link-state 資料，再各自以自己為 root 執行 SPF。要區分三階段：故障被偵測、更新 LSDB（LSA flooding）、SPF 與 route 安裝。鄰接 Full 不代表 FIB 一定符合預期（成本、policy、next hop 或目的 prefix 也可能有問題）。link down 可能立即觸發偵測，黑洞故障須等待 dead interval 或再使用 BFD 等機制。

獨立例：P-Q cost 3、Q-R cost 5、P-R cost 12；P 到 R 原為 P-Q-R cost 8，Q-R down 後 LSA 反映邊移除，P 的 SPF 結果直走 R cost 12。只有路徑重跑不是測得真實收斂時間。以圖抽象 area 內 link，使用 Dijkstra（[Lab 13](../13-lab/README.md)），追蹤前驅形成路徑；將斷線事件轉化成新的 LSDB graph snapshot。

## 實作任務
建模一個 area 0：A-B cost 10、B-C cost 10、A-C cost 50、C-D cost 5。起點 A、目的 D。輸入任一 LSDB snapshot，輸出路徑及成本；事件中保留故障前與更新後兩份結果，且 unreachable 明確表示。

驗收：
- 初始 LSDB：A-B-C-D、cost 25。
- B-C 移除：A-C-D、cost 55。
- 再移除 A-C：D unreachable。
- 恢復完整 LSDB：初始路徑恢復。
- 清楚區分上述結果比較與真實故障偵測/timer 測量。

### 實機補充：用 FRR 觀察三角形 OSPF
具備隔離 Linux VM 時，將 A、B、C 組成三角形，再讓 C 宣告 loopback prefix 198.51.100.3/32（代表目的 D）；每條 link 用獨立 /30、彼此可達。使用 FRR `router ospf`、`ospf router-id` 設獨立 router ID；介面下 `ip ospf area 0`、`ip ospf network point-to-point` 及 `ip ospf cost`，loopback 被宣告入 area。獨立配置例：一台 P 的 eth1 與 Q 對接，設定 `ip address 192.0.2.1/30`、`ip ospf area 0`、`ip ospf cost 7`。IP address 在 FRR interface context 設定。

任務：證明 A 到 C loopback 初始經 B，故障 B-C 後改直連 C；恢復後再改 B。A-B、B-C cost=10、A-C=50；以 `show ip ospf neighbor`、`show ip ospf database`、`show ip route 198.51.100.3/32` 分別收集鄰接、LSDB、路由證據。不要只記 ping 成功，亦不要假定固定收斂秒數。設備操作未在教材產生環境執行。

## 掌握程度檢查
1. 若 B-C cost 從 10 提高至 60，A 到 D 走哪邊？為何？
2. OSPF 鄰居 Full 就保證能存取目的服務嗎？
3. 介面仍 up 但雙向 Hello 消失，應看哪些證據來區分偵測與 SPF 階段？

## 官方閱讀資源
- [RFC 2328：OSPFv2](https://www.rfc-editor.org/rfc/rfc2328.html)
- [FRRouting 10.4 OSPF](https://docs.frrouting.org/en/stable-10.4/ospfd.html)

[參考解答（完成後再看）](../../solutions/02-routing-datacenter/15-lab.md)
