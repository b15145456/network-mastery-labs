# Lab 39｜Mesh 故障診斷

**目標**：以多層證據定位 HTTP route 未附掛與網路失效的差異

**先備**：Lab 35、37。建議 45–90 分鐘；已能回答末尾問題且說明原因，可跳過。

## 學習教材

先固定 source/destination/port/time，然後依序確定 DNS、Service endpoints、L4 連線、mesh workload 註冊、L7 route/status。Istio 觀察工具：`istioctl analyze -n mesh-lab` 檢查組態；`istioctl ztunnel-config workloads` 顯示 ztunnel 認知；`kubectl get gateway,httproute -n mesh-lab -o yaml` 看 Gateway 與每個 parent status；`kubectl logs -n istio-system -l app=ztunnel --tail=100` 查連線；用 `kubectl -n mesh-lab get pods -l gateway.networking.k8s.io/gateway-name=echo-waypoint` 找 waypoint Pod，再執行 `istioctl proxy-config routes POD -n mesh-lab` 查實際代理路由。curl -v 可顯示 DNS 解析與 TCP/HTTP 連線結果，若需要更完整 DNS 証據可用叢集內既有診斷工具；本 fixture 不保證包含 dig。L4 指標與 HTTP response code 說明不同層。獨立例：DNS 成功、Service 無 endpoint 時，先查 selector/Pod Ready，而非調 mTLS。若 Route ResolvedRefs=False，可能是 backend 不存在或跨 namespace 未授權。

## 實作任務與驗收

模擬故障：建立 echo 的 Service-parent HTTPRoute，讓 /broken 導向不存在的 backend missing-api:80。使用 client-a 測試；收集 DNS/EndpointSlice、ztunnel workload、HTTPRoute conditions、waypoint route 設定。修復路由，/broken 應回 HTTP 200。提交故障證據、排除的假設以及最小修復；刪除路由。

## 掌握程度檢查

1. kubectl apply 成功為何不能保證路由可用？
2. ztunnel 可達但 HTTP 5xx，下一步要查哪層？
3. 修復後只測 Pod IP 足以結案嗎？

## 參考資料

[ztunnel troubleshooting](https://istio.io/latest/docs/ambient/usage/troubleshoot-ztunnel/) · [Istio analyze](https://istio.io/latest/docs/ops/diagnostic-tools/istioctl-analyze/)

**驗證狀態**：未驗證：本執行環境無 Kubernetes、Docker 或必要網路權限；以下為官方文件對照的實驗方案，實際結果須由學習者驗收。

[參考解答（完成後開啟）](../../solutions/04-istio-security/39-lab.md)
