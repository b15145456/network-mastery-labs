# Lab 33｜mTLS 強制與非網格流量

**目標**：用受控對照實驗證明 STRICT 阻擋繞過網格的明文來源

**先備**：Lab 32。建議 45–90 分鐘；已能回答末尾問題且說明原因，可跳過。

## 學習教材

Ambient 內部 ztunnel 使用 HBONE mTLS；應用看到的 HTTP 可仍是明文。PeerAuthentication 規定接收端 mTLS 要求，PERMISSIVE 允許沒有 mesh 身分的明文流量，STRICT 拒絕；ambient 不支援 DISABLE。加密不等於任意身分可存取。獨立例：在 namespace reports 對所有 workloads 設定 `apiVersion: security.istio.io/v1`、`kind: PeerAuthentication`、metadata.namespace=reports、spec.mtls.mode=STRICT。namespace policy 不需要 selector；若需精細管理，可依 workload label 選擇，portLevelMtls 指 workload port 而非 Service port。

用 `kubectl exec ... -- curl --max-time 5 -v http://...` 收集結果，搭配 `istioctl ztunnel-config certificates` 與 `kubectl logs -n istio-system -l app=ztunnel --tail=100` 輔助判斷身分與連線路徑；憑證存於代理不等於指定請求經 mTLS，配合 ztunnel access logs 中的 source/destination identity 及 HBONE 連線證據。不用 curl HTTP 狀態單獨推論 mTLS。

## 實作任務與驗收

用 mesh-lab/echo 的 FQDN 分別從 client-a 和 plain-lab/outsider 請求。記錄加入嚴格政策前後的四種觀察。驗收：兩來源基線可達，STRICT 後 mesh client 仍成功，outsider 不得成功；記錄 ztunnel 憑證或連線證據。刪除新建的 PeerAuthentication，確認恢復。

## 掌握程度檢查

1. 為何 HTTP URL 可以安全經由 mTLS？
2. STRICT 能禁止所有惡意 mesh workload 嗎？
3. 為何檢查 Service port 不能直接推導 PeerAuthentication port 規則？

## 參考資料

[PeerAuthentication](https://istio.io/latest/docs/reference/config/security/peer_authentication/)

**驗證狀態**：未驗證：本執行環境無 Kubernetes、Docker 或必要網路權限；以下為官方文件對照的實驗方案，實際結果須由學習者驗收。

[參考解答（完成後開啟）](../../solutions/04-istio-security/33-lab.md)
