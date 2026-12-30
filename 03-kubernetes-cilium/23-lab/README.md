# Lab 23 — Service 入口與來源 IP

**目標：** 能預測並實驗比較跨節點 Service 的入口可用性與來源 IP 保留。先備：[Lab 22](../22-lab/README.md)。約 60 分鐘。

## 學習教材

ClusterIP 提供叢集內穩定 VIP；NodePort 在 node 的指定 port 暴露 Service；LoadBalancer 通常由 infrastructure controller 分配外部入口（LB IPAM 見 Lab 28），不代表公網一定路由可達；ExternalName 則依 DNS CNAME，不是資料面代理。

kube-proxy 根據 Service/EndpointSlice 下發轉送規則（如 iptables 或 nftables），不是每個連線都經由 userspace proxy。Cilium kube-proxy replacement 使用 eBPF 實作 Service 選擇（Lab 24）。兩者遵循 Service API，但實作細節可能不同。

NodePort 的 `externalTrafficPolicy` 控制來自叢集外的流量：
- Cluster：入口 node 可以選其他 node 的可用 backend；在一般 SNAT 模式下跨節點轉送可能改寫 client 來源；可用入口較多。
- Local：只選入口 node 上的可用 backend，避免為跨 node 轉送而 SNAT；沒有本機 endpoint 的 node 可能無法服務。外部 LB 應追蹤 backend 與健康檢查。
- `internalTrafficPolicy` 是另一個欄位，用於叢集內部的 Service 流量，不可用它替代外部策略。

不同情境例：由四台 node 組成的 API 集群，只有 node A/C 有 Pod。若外部 monitor 直接對 B/D 的 NodePort 送請求，Cluster 可將其轉送到 A/C；Local 下 B/D 沒有本地 backend，通常不可用。假設 LB 有意義的 node 健康檢查，Local 可保留 client IP，供應用稽核，但負載按 node 分配可能不均。不要把 Source IP 保留等同應用層可信 X-Forwarded-For，也不要把 Cluster 理解為任何實作必然 SNAT（例如 DSR 有不同設計）。

## 實作任務

使用 [Lab 22](../22-lab/README.md) 的環境、`make_fixture lab23`（server 位於 worker2、probe 位於 worker）。建立 NodePort Service 名為 echo，Service port 80，target 8080，指定 nodePort 30081。API 用 `type: NodePort` 與 `ports[].nodePort`。

取得兩個 node 的 Docker bridge IP：
```bash
docker inspect network-labs-worker network-labs-worker2 --format '{{.Name}} {{(index .NetworkSettings.Networks "kind").IPAddress}}'
docker run --rm --network kind nicolaka/netshoot:v0.14 ip -4 address
```
用同一個外部容器（在 Docker kind bridge 而非 K8s Pod，目的是外部入口測試）執行 `curl -sS --max-time 3 http://NODE_IP:30081/client`，收集 echo 回傳的來源 IP。可用 `docker run --rm --network kind nicolaka/netshoot:v0.14 sh -c 'ip -4 address; curl ...; curl ...'` 確保記錄當次來源，或開啟互動 shell。

驗收：
1. Cluster policy 下兩個 worker IP 都可達唯一 backend，記錄 request 是否被 SNAT；以「跨節點」「本機」分開比較。
2. Local policy 下 backend 所在 node 應可達且觀察原始來源 IP；另一 node 無本機 endpoint，bounded curl 應失敗。
3. probe 仍可透過 ClusterIP DNS 呼叫 echo:80，說明該觀測與 externalTrafficPolicy 的關係。記錄實際輸出、不同實作可能性與入口選擇的工程取捨。
4. 清理 namespace。

## 掌握程度檢查

1. Local policy 已啟用，外部 LB 仍對所有 node 均勻輪詢，可能發生什麼？
2. 若將有標籤的 server 再增加到原本沒有 endpoint 的 worker，預測 Local 入口行為。
3. 為何不能以 Pod 內 curl ClusterIP 的來源 IP 直接推斷外部 NodePort 的來源 IP？

參考：[Service](https://kubernetes.io/docs/concepts/services-networking/service/)、[Source IP](https://kubernetes.io/docs/tutorials/services/source-ip/)、[Cilium kube-proxy replacement](https://docs.cilium.io/en/stable/network/kubernetes/kubeproxy-free/)。

**驗證狀態：** Bash 語法及相關 YAML 已靜態檢查；Kubernetes/Cilium 實機行為未驗證。

[參考解答（完成後開啟）](../../solutions/03-kubernetes-cilium/23-lab.md)
