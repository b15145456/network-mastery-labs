# Lab 45｜Hybrid Networking 與故障切換

**目標**：設計混合雲冗餘路徑並辨識非對稱回程與重疊 CIDR

**先備**：Lab 16、17、43、44。建議 45–90 分鐘；已能回答末尾問題且說明原因，可跳過。

## 學習教材

混合網路常用 VPN/IPsec 或專線連接 VPC/on-prem；BGP 動態交換 prefix，可利用 policy 控制哪個路徑優先（依平台可用的屬性與選路順序）。BGP session up 不代表目的 prefix 已被安裝：需檢查 received/advertised route、policy、RIB/FIB 與下一跳。Transit Gateway 是集中多網路路由的可選服務，非預設全互通。重疊 CIDR 造成不可區分路由，需重編址或受控 NAT（增加排查成本）。獨立例：兩條 VPN 都宣告 10.70.0.0/16，一條失效後另一條仍可用，但 failure detection 和 route withdraw 非零時間；stateful firewall 若看到不對稱流量可能丟棄。

## 實作任務與驗收

設計兩個站點 10.10.0.0/16、10.20.0.0/16 與 Cloud 10.100.0.0/16 的兩條冗餘連線。只允許各站點和 cloud 相互通訊，禁止站點間 transit。分析主連線撤回、backup 宣告錯 prefix、兩方向各選不同 tunnel 三個事件。輸出 advertised/accepted prefix 表與 failover 測試矩陣，標註 BGP、route table、防火牆與回程檢查點，說明 RTO 取證方式。再指出新站點 10.100.10.0/24 是否可直接加入。無需使用付費 AWS 資源。

## 掌握程度檢查

1. BGP session Established 為何仍會黑洞？
2. 為何單邊 local preference 不能保證雙向對稱？
3. 10.100.10.0/24 與 cloud 10.100.0.0/16 重疊有什麼問題？

## 參考資料

[AWS VPC connectivity](https://docs.aws.amazon.com/vpc/latest/userguide/extend-intro.html) · [RFC 4271](https://www.rfc-editor.org/rfc/rfc4271)

**驗證狀態**：未驗證：離線架構設計，未實際建立 VPN/BGP 雲端資源。

[參考解答（完成後開啟）](../../solutions/06-cloud-hybrid/45-lab.md)
