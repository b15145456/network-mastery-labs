# Lab 13｜L2 備援：STP 與 LACP

## 學習目標
能根據交換器拓樸預測 L2 備援路徑與聚合故障後的剩餘容量；先備：Ethernet、MAC learning、broadcast。

環境：Python 3.12（只用標準函式庫）；不需 root。此模型是可觀察的控制或資料平面抽象，並不是完整網路設備模擬器。建議先做文末的掌握程度檢查。

## 學習教材
交換器會泛洪未知目的 MAC 與 broadcast。如果三台交換器串成環，沒有 TTL 的 Ethernet frame 可能反覆轉送。STP 會選出 root bridge（Bridge ID 數值最小），各 non-root switch 選成本最低的 root port；每段網路再選 designated port，剩餘 redundant port 不轉送。成本相同才依 BPDU 比較其他 ID；本 Lab 刻意無平手。Rapid STP 透過狀態協商加速部分切換，但不能保證任何情境的收斂時間。

LACP（IEEE 802.1AX）在相鄰兩端協商實體埠組成一條邏輯 link aggregation group。STP 看的是邏輯鏈路，並不是讓同一 bundle 內的每條線各成一個獨立 STP path。若 2×10 Gbit/s 都 active，聚合總額定容量 20 Gbit/s，但單一 flow 常因雜湊留在一條成員，不等於單一 flow 有 20 Gbit/s。LACP 不是跨獨立兩台交換器的任意冗餘協定；MLAG 等設計須有多機協調。

獨立例：A（ID 10）、B（20）、C（30）形成三角形，成本 AB=2、AC=3、BC=8。root 是 A，B、C 直接到 A；BC 中 B 的 root path cost 2 比 C 的 3 更低，B 為 designated，C 端阻擋。若 AC 中斷，C 只能走 C-B-A。若 BC 本身是兩條 1G active member，損失一條仍有 1G，但若最小 active member 門檻是 2 整個 bundle 會 down。

建模：用無向圖代表邏輯鏈路；從 root 計算最短路徑，每台非根取通往 root 的 predecessor。沒有環、且距離成本沒有平手的條件下，這能檢查本題的轉送樹。Dijkstra 在正成本圖上反覆取目前距離最短的節點、以其距離加邊成本更新鄰居距離。真實 STP 還有 BPDU 選擇、埠角色、狀態與 timers；不要把模型當作 RSTP 收斂測量。

## 實作任務
設計一個小型模型，以 R=Bridge ID 10、S=20、T=30，鏈路 R-S 成本 4、R-T 成本 8、S-T 成本 5。S-T 是 2 條 10 Gbit/s 的 bundle。

輸入可指定斷線的邏輯邊、bundle active member 數與最少 active member。輸出 root、每台 switch 的 root path cost、未用於轉送樹的鏈路兩端，及 bundle 剩餘容量。假設同一鏈路兩端成本一致，不允許平手，任一節點失去連通時明確回報而非默默產生假路徑。

驗收：
- 正常：root R；成本 R=0、S=4、T=8；S-T 不屬於 forwarding tree，T 端阻擋；bundle active capacity 20G。
- R-T 故障時 T 改走 S，成本 9；剩餘邊均在樹中。
- bundle 剩一條且門檻=1，容量 10G 仍存在；門檻=2，邏輯鏈路不存在。零條容量為 0。
- 孤立節點需回報 disconnected。

## 掌握程度檢查
1. R-T 故障但 S-T bundle 剩一條、門檻為一，T 會怎麼走？若提高門檻為二呢？
2. 為何把一個 20G 的 bundle 拆成兩條實體 STP link 會改變拓樸語意？
3. 一個 15 Gbit/s TCP flow 是否必然可以使用 2×10G 的 20G？說明理由。

## 官方閱讀資源
- [Linux bridge：STP 與 bridge 屬性](https://docs.kernel.org/networking/bridge.html)
- [Linux bonding：802.3ad、hash policy 與 min_links](https://docs.kernel.org/networking/bonding.html)

[參考解答（完成後再看）](../../solutions/02-routing-datacenter/13-lab.md)
