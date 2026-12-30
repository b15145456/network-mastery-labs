# Lab 28 — Cilium LoadBalancer IPAM

**目標：** 能規劃、驗證並診斷有限的 Service 外部 IP 分配，區分地址配置與實際可達性。先備：[Lab 23](../23-lab/README.md)。約 50 分鐘。

## 學習教材

Pod IPAM 給工作負載分配網路位址；Service ClusterIP 由 Kubernetes 的 Service CIDR 負責；Cilium LB IPAM 則對 LoadBalancer Service 從 CiliumLoadBalancerIPPool 分配外部 IP，寫入 `status.loadBalancer.ingress`。它不會自行讓任何實體網路路由到該 IP。IP 配置與網路公布必須分開驗證。

例如給標記 env=test 的 Service 兩個實驗用 IP（以下使用 RFC 5737 測試網段，不應對外公布）。同一叢集不要建立重疊的 pool。
```yaml
apiVersion: cilium.io/v2
kind: CiliumLoadBalancerIPPool
metadata:
  name: test-pool
spec:
  blocks:
    - start: "192.0.2.20"
      stop: "192.0.2.21"
  serviceSelector:
    matchLabels:
      env: test
```
沒有匹配的 pool 或所有地址已分配時，Service 可能保持 pending，應看 `kubectl get svc NAME -o yaml` 的 status.conditions（LB IPAM request satisfied 與否）、`kubectl get ciliumloadbalancerippools` 的池狀態。pool 修改可能導致重新分配，生產切換前要先規劃 DNS TTL/既有連線。label selector 便利，但若租戶都能修改 Service label，不應當成隔離安全界線；可利用 `io.kubernetes.service.namespace` selector 配合 RBAC。

可達性：L2 announcements 由 node 回應外部 ARP/NDP，適合同 broadcast domain，但單一 IP 有當選 node 的瓶頸/故障收斂；BGP control plane 向 router 公告 prefix/路由，可跨 L3、配合 ECMP，但需 router peering、路由過濾和網路管理。本 Lab 刻意不啟用 L2/BGP，僅驗證 IPAM，不能以 curl 不通判定 IPAM 壞掉。

## 實作任務

`make_fixture lab28`，使用文檔測試範圍 192.0.2.64–192.0.2.65。設定一個只分配給 namespace lab28 且 `exposure: lab` 標籤的 pool。資源是 cluster-scoped，小心不可在非實驗集群執行。

建立三個 LoadBalancer Service（lb-a、lb-b、lb-c），皆 selector app=echo，80 → 8080，exposure: lab。確認前兩個取得不同 IP（不限定誰取得哪個），再建立第三個以重現耗盡。額外建立 lb-outside，但沒有 exposure 標籤。所有 Service 都在 lab28，以便隔離。

驗收：
1. pool 僅有兩地址；lb-a/b 取得不同地址。lb-c 與 lb-outside 均無 LB IP，且能從 pool 與 Service condition 說明「地址耗盡」和「沒有匹配池」。
2. 刪除 lb-a，lb-c 在控制器收斂後取得釋出的 IP；lb-outside 仍無地址。
3. lb-b 的 ClusterIP DNS 請求依然可用，但本 Lab 無對外路由公布；不得把 LB IP status 當外部可達證明。
4. 最後刪除 lab28 namespace 及本次 pool。

## 掌握程度檢查

1. pool 可分配 IP=192.0.2.64，Service status 也顯示它，外部 router 完全沒有對應路由。此時哪個系統能力已證明？哪個尚未？
2. 若刪除正在使用的 pool 或修改 address blocks，可能影響哪些相依系統？
3. 兩個網段相隔 router 且都需要服務可達，L2 公布與 BGP 的條件與取捨為何？

參考：[LB IPAM](https://docs.cilium.io/en/stable/network/lb-ipam/)、[L2 Announcements](https://docs.cilium.io/en/stable/network/l2-announcements/)、[BGP](https://docs.cilium.io/en/stable/network/bgp-control-plane/bgp-control-plane/)。

**驗證狀態：** Bash 語法及相關 YAML 已靜態檢查；Kubernetes/Cilium 實機行為未驗證。

[參考解答（完成後開啟）](../../solutions/03-kubernetes-cilium/28-lab.md)
