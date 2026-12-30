# Lab 24 — CNI 與 Cilium eBPF datapath

**目標：** 能把 Kubernetes Service/Pod 資源對照到 Cilium endpoint 與 BPF Service backend。先備：[Lab 22](../22-lab/README.md)、[Lab 23](../23-lab/README.md)。約 60 分鐘。

## 學習教材

容器 runtime 建立 network namespace 後，透過 CNI plugin 配置 Pod 介面、IP 與路由，並由 CNI 實作網路連通性。CNI 是規範與呼叫介面，不是特定 datapath；Cilium 在每個 node 上以 Agent 管理 endpoint、IP/identity、BPF map 和程式，Operator 管理叢集層級資源（例如部分 IPAM）。eBPF 程式經核心 verifier 檢查後，依 hook 在封包或 socket 事件執行；BPF map 是核心/userspace 可共享的狀態結構。Cilium 可在 socket 層挑 Service backend，也可在 packet path 做 NAT、policy、routing。實際 hook 隨配置改變。

獨立例：某 Service VIP 10.96.20.1:7000 對應 endpoint 10.244.1.3:9000 與 10.244.2.4:9000。若其中一個被刪除，Kubernetes EndpointSlice 先更新，Cilium Agent watch API，再更新自己的 LB data；此期間可能有暫時不一致。應查看 Service frontend → backend map，不能從一張 tcpdump 沒看到 VIP 就判定 Service 沒運作（socket-LB 可能在封包產生前已做轉換）。

Cilium Agent 內含 `cilium-dbg`：
- `status --verbose`：feature 配置與健康狀態。
- `endpoint list`：本 node 管理的 endpoint、security identity。
- `service list`、`bpf lb list`：Agent 認知與對應的核心 LB maps。
- `kubectl -n kube-system get pods -l k8s-app=cilium -o wide`：對照 Agent 所在 node。

Agent 能看到本地 endpoint；跨節點 endpoint 的 IP/identity 可能在 IPCache，不能期待遠端 endpoint 也列入本地 endpoint list。eBPF map 查詢是低階讀取，不該直接改寫 map 修復 API；可能被 controller 覆蓋。

## 實作任務

`make_fixture lab24`，建立名為 app 的普通 Service (80 → 8080)。在 client node 與 server node 各找到 Cilium Agent，回報以下證據：

1. 哪個 Agent 管理 server/probe，各 endpoint IP/identity 為何？
2. 哪個 datapath 取代 kube-proxy？證明不是以 kube-proxy Pod 存在與否的單一猜測。
3. Service backend map 包含正確的 VIP:80 與 backend IP:8080；HTTP 成功。
4. 刪除 server Pod 並等 EndpointSlice 收斂，重看 LB maps。證明何者移除、何者仍留。不要假定 map 顯示的行順序和格式。若刪除沒有 ready backend 的 frontend 是否保留依實作觀察。
5. 清理 namespace。

## 掌握程度檢查

1. A node 沒在 endpoint list 看到 B node 的 Pod，但 A 能連它；矛盾嗎？
2. 若從 Pod capture 只有 backend IP，沒有 Service VIP，這能證明應用沒有使用 Service 嗎？
3. EndpointSlice 列出 ready backend，但 BPF map 長期缺少該 backend，該先調查 control plane 還是直接手改 map？

參考：[Cilium introduction](https://docs.cilium.io/en/stable/overview/intro/)、[kube-proxy replacement](https://docs.cilium.io/en/stable/network/kubernetes/kubeproxy-free/)、[Cilium command reference](https://docs.cilium.io/en/stable/cmdref/)。

**驗證狀態：** Bash 語法及相關 YAML 已靜態檢查；Kubernetes/Cilium 實機行為未驗證。

[參考解答（完成後開啟）](../../solutions/03-kubernetes-cilium/24-lab.md)
