# Lab 40｜Mesh 架構與信任域遷移

**目標**：提出可回滾的信任根與資料平面遷移方案

**先備**：Lab 31–39。建議 45–90 分鐘；已能回答末尾問題且說明原因，可跳過。

## 學習教材

Sidecar 每 Pod 有代理，提供出入站 L7；Ambient 分離 L4 和目的端 L7，適合循序加入，但須了解直接 Pod 流量、ingress、非 mesh 來源、網路政策互動。Istio CA 簽發短效 workload certificate；trust domain 界定 principal 命名，跨叢集信任還需根信任、網路可達、服務發現與網路拓撲，不能只共享名稱。獨立例：三服務中僅 billing 需 HTTP path 授權，先做 ambient L4 baseline，再針對 billing 部署 waypoint，將故障域與資源成本隔離。CA 輪替須有 old/new 根共存期間，避免舊/new leaf 互不信任。cert-manager 可管理 ingress 憑證，但不自動代表 Istio workload CA 被輪替。

## 實作任務與驗收

設計實驗性遷移方案：原本 12 個服務用 sidecar，4 個需要 L7 path 授權，另有 2 個非 mesh client。兩個 cluster 使用不同 CA，需求為跨 cluster 加密與雙方身分允許，不能中斷既有請求。交付流量圖、逐步 rollout/rollback 門檻、憑證信任矩陣（舊 leaf/新 leaf × 舊根/雙根/新根）、失敗注入與證據項目。驗收：不得只憑 ingress TLS 宣稱全鏈路安全，不可直接移除舊根；識別不經 waypoint 的請求。

## 掌握程度檢查

1. 同 trust domain 是否保證跨 cluster mTLS 成功？
2. 為何先部署雙根信任再簽新 leaf？
3. Ambient 是否必然比 sidecar 適合所有服務？

## 參考資料

[Istio deployment models](https://istio.io/latest/docs/ops/deployment/deployment-models/) · [Istio security](https://istio.io/latest/docs/concepts/security/) · [cert-manager](https://cert-manager.io/docs/)

**驗證狀態**：未驗證：設計評審用參考方案，未執行跨叢集或 CA 輪替。

[參考解答（完成後開啟）](../../solutions/04-istio-security/40-lab.md)
