# Network Mastery Labs｜現代網路工程精熟課程

以封包、系統與資料平面的可觀察證據，建立從傳統網路到 Cloud Native / Service Mesh 的完整核心能力。不是單一大型專案，也不是證照題庫。

## 學習目標與先備能力

完成後能從 L2/L3/L4 一路追蹤到 L7，理解控制平面與資料平面的差異，部署與診斷網路隔離、路由、網路安全、服務轉送，以及在設計時量化可用性、延遲、容量與故障域。

適用對象：已具備基本 CLI、Linux、任一程式語言與 Kubernetes 操作概念的工程師。課程不假設已會進階網路；每個 Lab 可先做掌握程度檢查。若能解釋原因並重做，便跳過。已有的能力不必重複學習。

## 如何使用

1. 從下方能力地圖選擇 Lab，先答末尾的 2–3 題掌握程度檢查。
2. 不熟的觀念先讀該 Lab README 的教材和獨立範例；完成任務前不要閱讀 solutions。
3. 自行完成任務，依驗收標準保留輸出、封包或組態證據，並解釋為什麼；不以抄寫或測試通過作為唯一成果。
4. 比對獨立的參考解答與取捨。若教材不足，記下缺漏，再更新本 Lab。
5. 將狀態改為「已完成」，安排 3–7 天後不看教材重做，記錄重做日期。教材版本不等同學習進度。

課程有 46 個 Micro Labs，通常每個 45–90 分鐘（首次配置環境另計）；每次只需要開本 README 和當前 Lab。經驗較多者建議先做 12、17、24、26、30、33、35、39 的自我診斷，再往前補缺口。

## 實驗環境與驗證範圍（2026-12-30）

- 本機模型/loopback：Python 3.12.16、OpenSSL 3.5.10、curl 8.14.1；Linux iproute2 6.15.0。多數純模型與 loopback 實驗的參考 assertions 可直接執行。
- Lab 07–10、12、15–19：獨立 Linux VM，需要 sudo、iproute2、iputils-ping、nftables、conntrack、tcpdump；FRRouting/containerlab 選用實驗需 Docker。實際權限及版號以各 Lab 為準。
- Lab 22–30：依 [Lab 22](03-kubernetes-cilium/22-lab/README.md) 建立獨立 kind cluster（Kubernetes 1.34.0、Cilium 1.20.6，Gateway API v1.6.3）。推薦 Linux kernel 6.6、4 vCPU、8 GB RAM。
- Lab 32–39：依 [Lab 32](04-istio-security/32-lab/README.md) 使用另一個獨立 kind cluster（Kubernetes 1.35、Istio 1.32.2、Gateway API v1.6.1）。不要把 Ambient 與 Cilium 的首次實驗混在一個 cluster。
- 企業與雲端：合成量測與離線架構設計，無需實體 AP 或付費 AWS；若要做實體延伸，僅用自有、隔離且獲授權的設備。
- **驗證揭露**：每份解答都註明已執行的測試與限制。編製環境無 Docker/Kubernetes、CAP_NET_ADMIN 與實體網路設備；涉及這些的 datapath / 真實故障注入尚未實測，部分已做 Bash/YAML 靜態驗證或確定性模型驗證。絕不將模型結果等同實際叢集行為。雲端架構也未部署。遵循各 Lab 官方資料與版本，部署前確認相容性。

## 能力地圖與進度

### 封包原理與 Linux 網路

| Lab | 完成後能做到什麼 | 先備 Lab | 狀態 | 重做日期 |
|---|---|---|---|---|
| [01](01-packet-linux/01-lab/README.md) | 預測 Ethernet/VLAN FDB 與 ARP 轉送 | — | 未開始 | — |
| [02](01-packet-linux/02-lab/README.md) | 由 IPv4/IPv6 prefix 預測下一跳與 ND | 01 | 未開始 | — |
| [03](01-packet-linux/03-lab/README.md) | 用 TCP 序號、ACK、window 診斷重傳 | 02 | 未開始 | — |
| [04](01-packet-linux/04-lab/README.md) | 依 UDP/DHCP/DNS 交易定位錯誤 | 02 | 未開始 | — |
| [05](01-packet-linux/05-lab/README.md) | 計算 MTU/MSS 並定位 PMTUD black hole | 02、03 | 未開始 | — |
| [06](01-packet-linux/06-lab/README.md) | 由 HTTP/TLS/QUIC 診斷失敗層級 | 03、04 | 未開始 | — |
| [07](01-packet-linux/07-lab/README.md) | 建立 netns/veth/bridge 隔離拓樸 | 01、02 | 未開始 | — |
| [08](01-packet-linux/08-lab/README.md) | 依 RPDB 及 source 選擇 Linux 出口 | 02、07 | 未開始 | — |
| [09](01-packet-linux/09-lab/README.md) | 證明 NAT、conntrack 與 firewall 行為 | 03、07 | 未開始 | — |
| [10](01-packet-linux/10-lab/README.md) | 使用 tc/netem 量化延遲與方向 | 07 | 未開始 | — |
| [11](01-packet-linux/11-lab/README.md) | 寫出 TCP framing、UDP datagram socket | 03、04 | 未開始 | — |
| [12](01-packet-linux/12-lab/README.md) | 從封包與連線證據定位根因 | 03、06 | 未開始 | — |

### Routing 與 Data Center

| Lab | 完成後能做到什麼 | 先備 Lab | 狀態 | 重做日期 |
|---|---|---|---|---|
| [13](02-routing-datacenter/13-lab/README.md) | 預測 STP/LACP 備援路徑和容量 | 01 | 未開始 | — |
| [14](02-routing-datacenter/14-lab/README.md) | 推導 LPM/ECMP 的 FIB 選路 | 02 | 未開始 | — |
| [15](02-routing-datacenter/15-lab/README.md) | 證明 OSPF link-state 故障收斂 | 13、14 | 未開始 | — |
| [16](02-routing-datacenter/16-lab/README.md) | 判讀 BGP 鄰接、傳播與撤回 | 14 | 未開始 | — |
| [17](02-routing-datacenter/17-lab/README.md) | 以 BGP policy 控制主備與失效 | 16 | 未開始 | — |
| [18](02-routing-datacenter/18-lab/README.md) | 診斷 VXLAN VTEP、VNI、MTU | 01、04、05 | 未開始 | — |
| [19](02-routing-datacenter/19-lab/README.md) | 解釋 EVPN MAC/VTEP 控制平面 | 16、18 | 未開始 | — |
| [20](02-routing-datacenter/20-lab/README.md) | 判斷 RDMA/RoCE ECN/PFC 壅塞 | 03、10 | 未開始 | — |
| [21](02-routing-datacenter/21-lab/README.md) | 比較 HA 故障域、N+1 容量 | 13、14 | 未開始 | — |

### Kubernetes、Cilium、eBPF

| Lab | 完成後能做到什麼 | 先備 Lab | 狀態 | 重做日期 |
|---|---|---|---|---|
| [22](03-kubernetes-cilium/22-lab/README.md) | 從 Pod、Service、EndpointSlice、DNS 追蹤轉送 | 02、03、04 | 未開始 | — |
| [23](03-kubernetes-cilium/23-lab/README.md) | 預測 Service 入口與來源 IP 保留 | 22 | 未開始 | — |
| [24](03-kubernetes-cilium/24-lab/README.md) | 對照 CNI、eBPF map 與 Cilium endpoint | 22、23 | 未開始 | — |
| [25](03-kubernetes-cilium/25-lab/README.md) | 以 Cilium 實作 L3/L4 與 L7 policy | 22、24 | 未開始 | — |
| [26](03-kubernetes-cilium/26-lab/README.md) | 用 Hubble flow 診斷拒絕與錯誤 | 24、25 | 未開始 | — |
| [27](03-kubernetes-cilium/27-lab/README.md) | 以 Gateway API 實作 HTTP host/path 路由 | 22、23 | 未開始 | — |
| [28](03-kubernetes-cilium/28-lab/README.md) | 分辨 LB IPAM 與網路公告 | 23 | 未開始 | — |
| [29](03-kubernetes-cilium/29-lab/README.md) | 辨識 WireGuard 透明加密與服務 mTLS | 24、26 | 未開始 | — |
| [30](03-kubernetes-cilium/30-lab/README.md) | 用分層證據排除 K8s 網路故障 | 22、24–26 | 未開始 | — |

### Istio Ambient、Service Mesh 與安全

| Lab | 完成後能做到什麼 | 先備 Lab | 狀態 | 重做日期 |
|---|---|---|---|---|
| [31](04-istio-security/31-lab/README.md) | 建立 TLS 信任鏈與驗證名稱 | 06 | 未開始 | — |
| [32](04-istio-security/32-lab/README.md) | 證明 Istio Ambient/ztunnel 資料平面 | 22、31 | 未開始 | — |
| [33](04-istio-security/33-lab/README.md) | 驗證 mesh mTLS STRICT | 32 | 未開始 | — |
| [34](04-istio-security/34-lab/README.md) | 以 ServiceAccount 做 L4 授權 | 33 | 未開始 | — |
| [35](04-istio-security/35-lab/README.md) | 以 Waypoint 做 HTTP L7 授權 | 34 | 未開始 | — |
| [36](04-istio-security/36-lab/README.md) | 配置 Gateway API 入口 TLS 與路由 | 27、31、32 | 未開始 | — |
| [37](04-istio-security/37-lab/README.md) | 驗證 waypoint 加權路由 | 35、36 | 未開始 | — |
| [38](04-istio-security/38-lab/README.md) | 計算 timeout/retry budget 與放大效應 | 03、36 | 未開始 | — |
| [39](04-istio-security/39-lab/README.md) | 定位 mesh route 與 L4/L7 故障 | 35、37 | 未開始 | — |
| [40](04-istio-security/40-lab/README.md) | 設計 sidecar/ambient 與信任域遷移 | 31–39 | 未開始 | — |

### 企業網路、Wi-Fi、AAA、VPN

| Lab | 完成後能做到什麼 | 先備 Lab | 狀態 | 重做日期 |
|---|---|---|---|---|
| [41](05-enterprise/41-lab/README.md) | 以 RF 數據診斷 Wi-Fi、漫遊問題 | 01、03 | 未開始 | — |
| [42](05-enterprise/42-lab/README.md) | 由 EAP/RADIUS/NAS/DHCP 紀錄診斷 NAC | 04、41 | 未開始 | — |
| [43](05-enterprise/43-lab/README.md) | 規劃 VPN route/AllowedIPs、Tunnel MTU | 05、08 | 未開始 | — |

### 雲端、Hybrid Network 與 Automation

| Lab | 完成後能做到什麼 | 先備 Lab | 狀態 | 重做日期 |
|---|---|---|---|---|
| [44](06-cloud-hybrid/44-lab/README.md) | 推導 VPC 路由、SG/NACL、NAT 雙向路徑 | 08、09、14 | 未開始 | — |
| [45](06-cloud-hybrid/45-lab/README.md) | 設計 hybrid BGP 冗餘與 route policy | 16、17、43、44 | 未開始 | — |
| [46](06-cloud-hybrid/46-lab/README.md) | 產出可重複的網路變更計畫 | 14、17 | 未開始 | — |

## 全課程涵蓋範圍與延伸

本版包含實務核心的網路協定、Linux、資料中心、Kubernetes、Cilium、Istio、企業網路與雲端。網路領域沒有可窮盡的固定清單；本版尚未完整實作 ISP/MPLS/SR、光纖/光傳輸、5G core、實體交換器 ASIC、完整硬體 RoCE、真實企業無線認證、多雲及正式規模壓測；這些應依後續目標增補獨立 Labs。Cilium BGP/L2 announcement、Istio sidecar/多叢集與實際 CA 遷移等在本版以觀念、設計或延伸資料涵蓋，不宣稱已完成實機驗證。

## 最小目錄

- 各主題的 `NN-lab/README.md`：教材、任務、驗收及掌握程度檢查。
- `solutions/<topic>/NN-lab.md`：參考解答與檢查題答案。
- `starter/`：只在故障案例等確實需要預置環境時建立。
- 私鑰、kubeconfig、真實封包、個人資訊、正式 IP/帳密都不應提交。

參考解答為練習用，不是可直接上線的正式網路組態。
