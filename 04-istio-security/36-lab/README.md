# Lab 36｜Gateway API 入口 TLS 與路由

**目標**：建立可驗證 TLS 終止與 Host/Path 匹配的入口

**先備**：Lab 27、31、32。建議 45–90 分鐘；已能回答末尾問題且說明原因，可跳過。

## 學習教材

GatewayClass 選 controller；Gateway 管 listener（port、protocol、hostname、TLS certificateRefs）；HTTPRoute 透過 parentRefs 綁定 listener，rules 選 backendRefs（Service port）。不同實作可同時存在，因此應查看 GatewayClass controllerName。Route 的 Accepted 與 ResolvedRefs 不等於完整流量已通。獨立例：Gateway class=istio、HTTPS listener hostname=reports.example、TLS mode Terminate、certificateRefs 指同 namespace secret；HTTPRoute hostnames=reports.example、path.type PathPrefix/value /daily、backendRefs 指 reports:80。同 namespace 預設可 attach。用 `kubectl create secret tls NAME --cert=leaf.crt --key=leaf.key`；Gateway status 檢查 Programmed，Route status.parents 看 Accepted/ResolvedRefs。kind 沒有雲端 LB，改 port-forward Gateway 建立的 Service，curl --resolve 域名:本機埠:127.0.0.1 與 --cacert 測試。TLS 在 gateway 終止不代表 backend 已啟用 mTLS。

## 實作任務與驗收

用 Lab 31 原理自行簽發只給 api.example 的憑證（不要提交私鑰），建立名稱為 edge 的 Istio Gateway 與 HTTPRoute，讓 /v1 前綴導向 echo:80。驗收：本機可信 CA 且正確 hostname 的 /v1 回 200；/unknown 回 404；不信任 CA 或 hostname 錯誤 TLS 驗證失敗。提供 Gateway/Route conditions；只做本機 port-forward，不暴露外部網路。完成刪除本 Lab Gateway、HTTPRoute、Secret。

## 掌握程度檢查

1. Gateway Programmed 為何仍可能返回 404？
2. TLS Secret 正確但 HTTPRoute parentRefs namespace 不允許時會怎樣？
3. 為何不能用 curl -k 當成功證據？

## 參考資料

[Istio Gateway API](https://istio.io/latest/docs/tasks/traffic-management/ingress/ingress-control/) · [HTTP routing](https://gateway-api.sigs.k8s.io/guides/http-routing/)

**驗證狀態**：未驗證：本執行環境無 Kubernetes、Docker 或必要網路權限；以下為官方文件對照的實驗方案，實際結果須由學習者驗收。

[參考解答（完成後開啟）](../../solutions/04-istio-security/36-lab.md)
