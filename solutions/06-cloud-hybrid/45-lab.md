# 45｜Hybrid Networking 與故障切換：參考解答

**驗證狀態**：未驗證：離線架構設計，未實際建立 VPN/BGP 雲端資源。

## 參考解答與設計取捨

Cloud 只接收兩站自己的 /16；只向站點提供 cloud /16；站點側只接受 cloud /16。兩個站點 attachment 路由表不得提供其他站點 prefix 或經 firewall 拒絕，雙方向 policy 明確對齊。主 withdraw 後應改由 backup；看 RIB/FIB 變更時間、連線恢復與 loss duration，不能只用 session 恢復。backup 若宣告 10.101.0.0/16，prefix filter 應拒絕、failover 測試失敗，表示路由冗餘不成立；兩方向不同 tunnel 時排查 firewall state/NAT。新的 /24 與 cloud 重疊，優先重編址，否則設計隔離 NAT 並保留映射。

## 掌握程度檢查答案

1. received prefix 未被接受、下一跳失效或資料平面被阻擋。2. local preference 只影響本 AS 的出口選擇。3. 目的路由歧義且 LPM 可能把原 cloud 內流導去錯處。
