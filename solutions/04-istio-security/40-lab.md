# 40｜Mesh 架構與信任域遷移：參考解答

**驗證狀態**：未驗證：設計評審用參考方案，未執行跨叢集或 CA 輪替。

## 參考解答與設計取捨

設計矩陣：舊 leaf 分別對舊根/雙根/新根＝通/通/拒；新 leaf＝拒/通/通（假設僅由各自 CA 簽署）。先建立隔離 cluster，驗證 ambient 支援與路徑，部署雙根並證明所有代理信任更新；逐批簽新 leaf、跨 cluster 雙向測試，再移除舊根；回滾保留老根與仍有效憑證，不能回滾到過期 leaf。sidecar → ambient 不應同 namespace 混合未驗證的 L7 組態；先用測試服務確認 CNI、Waypoint 及非 mesh client 例外，逐服務遷移。四服務各按安全域選 waypoint；另外兩 client 明確決策加入 mesh 或受限 gateway。監測 handshake error、拒絕率、p95、工作負載就緒與路由狀態。跨 cluster 官方拓撲/版本支援需逐項確認。

可回滾 rollout 與失敗注入評審範例（門檻是假設的演練 SLO，需用現況基線校正）：
- 畫資料路徑：來源 app → sidecar/ztunnel → 跨網路 gateway（拓撲需要時）→ 目的 ztunnel/waypoint → app；控制流為 Istiod/CA → 代理，非 request hop。先列 ingress、Pod IP、兩非網格 client 的額外路徑。
- 在所有代理都有雙根之前保持舊 leaf，不變更正式路由。以測試 workload 正反向握手；隔離一代理的信任更新，確認 alert 和回滾機制有效。
- Canary 一個只需 L4 的 workload，觀察 5 分鐘：原有探測成功率不低於基線、p95 不超過基線 20%、mTLS 錯誤沒有新增；未達門檻即停止擴大，恢復先前的工作負載 dataplane 與路由標籤，必要時重建受影響 Pod。
- 下一批加入需 path 授權的 workload 並部署 waypoint；用允許/拒絕的 method/path、Pod IP、入口與外部 client 測試防繞過。模擬 waypoint 不 Ready，證明授權不會 fail open。
- 跨 cluster 雙向驗證對方 principal、信任、服務發現；刻意撤去測試代理的新根，觀察握手失敗與復原。待所有 workload 換發且無舊 leaf 使用證據後，才移除舊根。保留可驗證的組態版本、信任 bundle 與未過期的恢復路徑；正式切換不可僅依固定等待時間。


## 掌握程度檢查答案

1. 不保證，根信任與連通性皆必要。2. 避免新 leaf 被仍只信任舊根的代理拒絕。3. 否，功能支援、故障域、維運成本與效能需量測。
