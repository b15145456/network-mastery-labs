# Lab 44｜Cloud VPC 分層路由與防火牆

**目標**：以雙向路徑解釋 VPC 的 route、SG 與 NACL

**先備**：Lab 08、09、14。建議 45–90 分鐘；已能回答末尾問題且說明原因，可跳過。

## 學習教材

VPC 具有 CIDR 和 subnet，subnet route table 以目的 prefix 選 target；public subnet 有 Internet Gateway 路由但 instance 還需公開位址等條件。private subnet 可經 NAT Gateway 發起 IPv4 Internet 流量；NAT 不提供任意 inbound 新連線。Security Group（SG）有狀態且允許規則；Network ACL（NACL）無狀態，按規則編號匹配，可 allow/deny；回程 ephemeral port 需明確允許。VPC endpoint 能讓支援的 AWS service 在私網存取（gateway/interface 類型不同）。獨立例：private client 連 HTTPS server:443，SG outbound 允許即使 SG inbound 沒開 ephemeral，回應仍可通過 SG；NACL 必須明確允許相應方向與 port。Flow Logs 可看 ACCEPT/REJECT 等，但非完整封包。

## 實作任務與驗收

不開 AWS 帳單資源。VPC 10.0.0.0/16，public 10.0.1.0/24，app 10.0.2.0/24，db 10.0.3.0/24。需求：app 可主動連 Internet 443；db 只接受 app 的 TCP 5432，不應主動連 Internet；外部不能直接連 app/db。分別畫 route、SG、NACL 與 NAT 放置位置，包含 app 來源 49152→db 5432 的回程。驗收：列出 4 個 allow/deny 測試矩陣，對 app→Internet、Internet→app、app→db、db→Internet 分別有結論及理由。

## 掌握程度檢查

1. private subnet 只因 route table 無 IGW，就必然不可被 Internet 間接存取嗎？
2. 為何 NACL ingress 不只需要 service port？
3. SG 若允許所有 outbound，db 是否必然能到 Internet？

## 參考資料

[AWS VPC route tables](https://docs.aws.amazon.com/vpc/latest/userguide/VPC_Route_Tables.html) · [SG/NACL](https://docs.aws.amazon.com/vpc/latest/userguide/infrastructure-security.html)

**驗證狀態**：未驗證：離線架構設計，未部署 AWS 資源。

[參考解答（完成後開啟）](../../solutions/06-cloud-hybrid/44-lab.md)
