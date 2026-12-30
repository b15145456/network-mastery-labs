# Lab 20｜RDMA / RoCE：壅塞與 QoS

## 學習目標
能解釋 ECN 與 PFC 在 RoCE 壅塞中的角色、從訊號診斷 buffer 問題；先備：Ethernet、IP、queue 與吞吐量。

環境：Python 3.12（只用標準函式庫）；不需 root。此模型是可觀察的控制或資料平面抽象，並不是完整網路設備模擬器。建議先做文末的掌握程度檢查。

## 學習教材
RDMA（Remote Direct Memory Access）允許具適當權限與註冊記憶體的節點透過 RNIC 傳輸，降低 CPU copy/介入；它仍受 NIC、memory registration、PCIe 與 fabric 限制。RoCE v1 在 L2；RoCE v2 將 RDMA 封裝於 UDP/IP（預設目的 port 4791），可 IP route。可靠 RDMA 傳輸的損失會帶來重送、延遲，故 fabric 通常配置 congestion management。

ECN 讓壅塞節點對支援 ECN 的 IP packet 標記 CE，接收端 RDMA 工具可透過 CNP（Congestion Notification Packet）回饋 sender 降低發送速率；ECN 不是 pause frame。Priority Flow Control (PFC) 在相鄰鏈路依 traffic priority 發 pause/resume，暫時避免特定 queue overflow、可能引發 head-of-line blocking、壅塞傳播甚至 deadlock。PFC 的 pause threshold 和 resume threshold 不同可以避免反覆震盪；resume 更低。ECN mark 常在 pause 更早觸發，但 threshold 設定受平台 buffer accounting、headroom、link speed、反應時間影響。不能照抄固定數值到真實網路。

獨立例：單一 priority queue 容量 100KB，ECN 門檻 40、PFC pause 70、resume 20。排入 50KB → 記錄 ECN signal；排入再 25KB → PFC pause；服務送出 60KB，剩 15KB → PFC resume。若 pause 尚未生效、殘餘 in-flight data 超過 25KB headroom，仍可能 overflow。

本次模型每個時間片先收指定 KB 再排出指定 KB，ECN signal 僅表示 queue 觸發條件而非精確逐封包 mark，PFC 也不真正控制 sender，允許模擬 in-flight data。這不是 RNIC 或實際交換器。

## 實作任務
實作單 priority queue 模型。容量 120 KB、ECN threshold 50 KB、PFC pause 90 KB、resume 30 KB。輸出每次 queue depth、ECN signal、pause/resume transition、drop KB。以 ingress 與 egress 分開的單一事件執行。以 queue >= ECN 為 mark 門檻；paused 時 depth <= resume 解除。
驗收：
- 初始 0；入 60：ECN signal true，未 pause，無 drop。
- 再入 40：depth 100，發 pause。
- pause 生效前再入 35：depth 120，drop 15；不得再次發 pause transition。
- 出 75：depth 45，仍 paused；再出 20：depth 25，發 resume。
- 出超過 queue depth 時 depth 最低 0。
- 說明模型結果只能證明 threshold logic，真實 queue 資料需設備計數器。

## 掌握程度檢查
1. 為何 ECN 已出現仍可能觀察到 PFC pause？
2. PFC 發出是否保證零 drop？從 headroom 解釋。
3. 開啟所有 priorities 的 PFC，有什麼工程風險？

## 官方閱讀資源
- [RFC 3168：ECN](https://www.rfc-editor.org/rfc/rfc3168.html)
- [NVIDIA Cumulus Linux RoCE 與 congestion control](https://docs.nvidia.com/networking-ethernet-software/cumulus-linux-41/Network-Solutions/RDMA-over-Converged-Ethernet-RoCE/)
- [Linux RDMA subsystem](https://docs.kernel.org/infiniband/index.html)

[參考解答（完成後再看）](../../solutions/02-routing-datacenter/20-lab.md)
