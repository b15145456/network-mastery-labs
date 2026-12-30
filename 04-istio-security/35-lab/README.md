# Lab 35｜Waypoint L7 授權

**目標**：建立服務層 HTTP method/path 授權與辨識繞過風險

**先備**：Lab 34。建議 45–90 分鐘；已能回答末尾問題且說明原因，可跳過。

## 學習教材

ztunnel 的 L4 授權不能看 HTTP method/path；waypoint 是目的服務的 Envoy L7 層。使用 `istioctl waypoint apply -n demo --name demo-waypoint --wait` 建立，Service 貼 `istio.io/use-waypoint=demo-waypoint` 即讓 mesh Service 流量導向它；指定 Service 需 `AuthorizationPolicy.spec.targetRefs` 指向 core group（空字串）、kind Service、name。獨立例：archive Service 的 ALLOW 僅匹配 `rules[].to[].operation.methods: ["GET"]` 與 `paths: ["/reports"]`。HTTPRoute routing 和授權是不同責任。注意直接 Pod IP、未入網來源及 ingress 可能不走預期 waypoint；正式環境須額外用 L4 policy 強制可信 waypoint 來源，不能僅靠 L7 規則。入口流量若要經 waypoint，還需確認所用版本的 ingress-use-waypoint 標籤與適用條件。

## 實作任務與驗收

部署 waypoint，只讓 echo Service 走 waypoint。允許 `GET /health`，拒絕 `POST /health` 與 `GET /admin`。以 client-a 測三種請求並記錄 HTTP code；使用 Service DNS（不是 Pod IP）。再比較直接 Pod IP 的行為，解釋為何不能宣稱整個 workload 已安全。刪除授權 policy，保留 waypoint 與 Service label 至 Lab 39。

## 掌握程度檢查

1. 為何 AuthorizationPolicy 的 targetRefs 不能換成 selector？
2. Pod IP 能否保證經過預設 service waypoint？
3. HTTPS 應用自身端到端加密時，代理是否一定能讀 path？

## 參考資料

[Waypoint](https://istio.io/latest/docs/ambient/usage/waypoint/) · [L7 功能](https://istio.io/latest/docs/ambient/usage/l7-features/)

**驗證狀態**：未驗證：本執行環境無 Kubernetes、Docker 或必要網路權限；以下為官方文件對照的實驗方案，實際結果須由學習者驗收。

[參考解答（完成後開啟）](../../solutions/04-istio-security/35-lab.md)
