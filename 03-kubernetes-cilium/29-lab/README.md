# Lab 29 — WireGuard 透明加密與 mutual authentication

**目標：** 能實證 Cilium 跨 node Pod 流量的透明加密，清楚說明它和服務身分驗證的安全邊界。先備：[Lab 24](../24-lab/README.md)、[Lab 26](../26-lab/README.md)。約 65 分鐘。

## 學習教材

加密保護資料機密性與傳輸完整性；authentication 驗證通訊端身分；authorization 判斷是否允許通訊。WireGuard 使用 node peer public keys 建立加密通道，Cilium 管理 peer/allowedIPs，使跨 node 的 Cilium-managed Pod traffic 不需應用修改即可加密。預設不是所有 node/host traffic 都加密，且同一 node Pod traffic 不跨實體 underlay，不能期待它通過 WG tunnel。可用 IPsec 作另一種透明加密；兩種皆有 MTU、封包開銷、核心支援及 key management 等取捨。

Cilium Mutual Authentication（beta）使用 SPIFFE/SPIRE 身分及 out-of-band mTLS handshake，對具有要求 authentication 的 policy 驗證 workload identity；正常資料連線本身不是由該 handshake 加密。若要服務資料機密性需另啟用 WireGuard/IPsec 等加密，或使用應用/mesh 的 TLS。不要因 Cilium 使用 mTLS 認證就宣稱每個 application request 都是由 workload-to-workload TLS 通道包覆；這與 sidecar/ambient mesh 等其他設計不同。WireGuard node key 也不能替代 application user 身分或 HTTP authorization。Lab 25 的 policy 仍應依需要保留。

例：假設 reports Pod 位於 node A，archive Pod 位於 node B。HTTP plain TCP 在兩端 Pod 可觀察，但跨 node underlay 上應轉為 WG UDP 51871 的加密封包。由 `cilium-dbg status` 看到 WireGuard peer 已配置只能證明 configuration；應增加流量觀測、成功交易與 peer activity 作為加密證據。若封包仍未到，檢查 UDP 51871、peer keys、allowedIPs、MTU 及跨 node 確認，而不是改 HTTP 協定。不要在 production capture 真實 payload。

## 實作任務

在專用 lab cluster 先 `make_fixture lab29`；記錄原設定與跨 node HTTP 的成功基線。使用 server 的 Pod IP（不是 proxy），從 probe 發出請求。再以 Cilium Helm upgrade（`--reuse-values --version 1.20.6`）設定 `encryption.enabled=true` 與 `encryption.type=wireguard`。等 Agent rollout，重新建立 lab29 fixture 以採新 MTU；不要啟用額外的 nodeEncryption。

從 worker 對應 Cilium Agent 查：
```bash
kubectl -n kube-system exec AGENT -c cilium-agent -- cilium-dbg status --verbose
kubectl -n kube-system exec AGENT -c cilium-agent -- cilium-dbg debuginfo --output json
```
取 encryption 區段、peers/allowed IPs、handshake time。另開 shell 於專用 kind worker network namespace 做 bounded capture：
```bash
docker run --rm --network container:network-labs-worker nicolaka/netshoot:v0.14 \
  timeout 15 tcpdump -nn -i eth0 'udp port 51871'
```
在 capture 時重複跨 node HTTP request；也可使用 Lab 26 的 Hubble `--encrypted` 作補充（若 datapath 事件有 encryption metadata）。避免從缺少某段 plaintext 就推斷已加密。

驗收：
1. 原先與啟用後 HTTP 都成功；Pod 在不同 node，status 顯示 WireGuard，peer/allowedIPs 對應 server 所在 node，且捕獲跨 node UDP 51871 activity。
2. 說明觀測到的是加密 underlay tunnel，而不是應用端 TLS；此實驗沒有驗證 workload mutual authentication。
3. 比較加密範圍、MTU 及除錯層次，最後刪 namespace 並關閉本 Lab 的 encryption（保留其他 Helm values）。

## 掌握程度檢查

1. 兩個 Pod 在同一 node 沒出現 UDP 51871，是否直接判定加密系統故障？
2. Cilium mutual authentication 成功，HTTP 的 application payload 在 underlay 是否必然已加密？
3. 啟用 WireGuard 後短 HTTP request 成功，但大型傳輸反覆 stall，該優先檢查什麼額外條件？

參考：[WireGuard transparent encryption](https://docs.cilium.io/en/stable/security/network/encryption-wireguard/)、[Cilium mutual authentication（beta）](https://docs.cilium.io/en/stable/network/servicemesh/mutual-authentication/mutual-authentication/)。

**驗證狀態：** Bash 語法及相關 YAML 已靜態檢查；Kubernetes/Cilium 實機行為未驗證。

[參考解答（完成後開啟）](../../solutions/03-kubernetes-cilium/29-lab.md)
