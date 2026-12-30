# Lab 21｜網路架構：HA、故障域與容量

## 學習目標
能以故障域、N+1 容量與可觀察驗證比較冗餘拓樸；先備：[Lab 13](../13-lab/README.md)、[Lab 14](../14-lab/README.md) 與基本 L3 topology。

環境：Python 3.12（只用標準函式庫）；不需 root。此模型是可觀察的控制或資料平面抽象，並不是完整網路設備模擬器。建議先做文末的掌握程度檢查。

## 學習教材
冗餘不能只數實體 link：兩條線接同一台 spine、走同一線槽或同一電源可能仍屬同一 failure domain。HA 要考慮獨立故障事件與容量，在故障後服務是否符合目標（非只 ping 成功）。leaf-spine fabric 可用 ECMP 提供多個路徑；不同 spine 應避免共同 failure domain，但 leaf 本身若是 single-homed 終端的唯一 attachment，該 leaf down 仍中斷該終端。

Oversubscription ratio 以同時可用的額定 access bandwidth / uplink bandwidth 計算；比值 >1 代表 access 全速時 uplink 不足。N+1 capacity 定義須依故障假設：為任一個指定故障域計算剩餘有效 service capacity；需保留維運/背景流量與 hash skew headroom。不應把理論 aggregate uplink 當成任何單 flow 保證。單一 leaf uplink 計算只是上限，實際還取決對端 leaf、東西向/南北向 traffic matrix、其他 bottleneck。

獨立例：某 leaf 有 3×10G access、2 條 20G uplink 分屬不同 spine，正常 oversub 30/40=0.75，任一 spine failure 容量剩 20G、ratio 1.5，若需求 18G 則容量模型通過；若兩條 uplink 接同一 spine/共用電源，該域 loss 則剩 0G，不符目標。

## 實作任務
以一座 leaf 為 capacity 計算邊界（access 4×25G、offered inter-leaf aggregate 72G），規劃兩種候選 uplink：
- A：2×40G，spine S1/S2；
- B：3×40G，spine S1/S2/S3；
- C：2×100G，兩條都接 S1；
- D：2×100G，接 S1/S2。
假定不同 spine 的故障獨立、對端 leaf 不形成瓶頸，不考慮 hash skew 時的理論上限。實作可接收任意 uplink/failure domain 的容量檢查，輸出正常和每一個 domain failure 後剩餘 Gbit/s、oversub ratio 與是否滿足 72G。再選擇一個可行配置並寫出仍未涵蓋的風險與可觀察驗收指標。

驗收：
- A 正常 80G、ratio 1.25，單 spine 失效剩 40G、ratio 2.5，不符合需求。
- B 正常 120G，失去任一 spine 剩 80G，通過理論容量條件。
- C 正常 200G，S1 故障剩 0（ratio infinity），失敗；不可假定每條 link 獨立。
- D 正常 200G，單 spine 故障剩 100G，通過。
- 至少列出兩項假設不成立造成的失效，以及實際驗收應觀察的 throughput、loss/latency 或 path distribution 證據。

## 掌握程度檢查
1. A 的 ping 在 S1 down 後成功是否代表符合 HA 目標？
2. B 與 D 都通過 72G 理論需求，若 single flow 需求為 60G，為何兩者可能不同？
3. 若兩個 spine 共用同一電源域，該如何修正 capacity model？

## 官方閱讀資源
- [RFC 7938：BGP-based data center network design considerations](https://www.rfc-editor.org/rfc/rfc7938.html)
- [RFC 2992：ECMP hash analysis](https://www.rfc-editor.org/rfc/rfc2992.html)

[參考解答（完成後再看）](../../solutions/02-routing-datacenter/21-lab.md)
