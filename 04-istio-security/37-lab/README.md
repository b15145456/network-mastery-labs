# Lab 37｜Waypoint 漸進流量分配

**目標**：透過 Service-parent HTTPRoute 驗證兩個版本的加權路由

**先備**：Lab 35、36。建議 45–90 分鐘；已能回答末尾問題且說明原因，可跳過。

## 學習教材

Gateway API 支援 mesh route：parentRefs 指向 Service（group=""、kind=Service）；需 waypoint 實際參與。backendRefs.weight 為比例而非絕對請求數。獨立例：inventory Service 送到 inventory-blue:80 weight=1、inventory-green:80 weight=3，長期比例約 25/75。小樣本及 connection reuse/負載平衡影響觀察，不能要求精確。部署兩個有可辨識版本的後端，避免以 Pod 名稱誤判。Route status 需確認 Accepted/ResolvedRefs。回滾調整比例或移除 route；無健康 backend 時可能出現 5xx，須監控。

## 實作任務與驗收

在 mesh-lab 建立 echo-v2 deployment/Service，HTTP response 字串必須可辨識為 v2；echo 作 v1（Lab 32 fixture args="-text=v1"）。若要建不同 image 參數，複用 Lab 32 Deployment 結構：metadata.name、spec.selector.matchLabels 與 template.metadata.labels 需改成新版本專屬名稱，containers.args 改為對應文字；保留 image 的 ENTRYPOINT。為 echo Service 建立附掛 route，將 80% 送 echo、20% 送 echo-v2。從 client-a 獨立發出 100 次請求並統計（容許 v2 8–35 次，0 個未知/失敗）。改為 100% v1，20 次皆回原版。刪除 route、echo-v2 deployment/Service。

## 掌握程度檢查

1. 20 次請求恰好 4 次 v2 是必要條件嗎？
2. 兩版本共用一個 Service 但 response 無版本字串，如何驗收？
3. 為何直接訪問 v2 Service 不代表 echo route 生效？

## 參考資料

[Istio L7](https://istio.io/latest/docs/ambient/usage/l7-features/) · [Gateway API traffic splitting](https://gateway-api.sigs.k8s.io/guides/traffic-splitting/)

**驗證狀態**：未驗證：本執行環境無 Kubernetes、Docker 或必要網路權限；以下為官方文件對照的實驗方案，實際結果須由學習者驗收。

[參考解答（完成後開啟）](../../solutions/04-istio-security/37-lab.md)
