# 44｜Cloud VPC 分層路由與防火牆：參考解答

**驗證狀態**：未驗證：離線架構設計，未部署 AWS 資源。

## 參考解答與設計取捨

public route local + 0/0→IGW，NAT 位於 public subnet 且有 EIP；app local + 0/0→NAT；db local only。app SG 出站 443、db SG/5432；db SG 入站 source app SG、5432，回程自動允許；app/db 不配置 public IPv4，不開直接 ingress。NACL 對 app→db 的 app 出站 5432、db 入站 5432、db 出站 49152（實作應用適用 ephemeral 範圍）、app 入站 49152 均允許；app Internet 路徑則 app 出站 443 入站 ephemeral，NAT 所在 public subnet NACL 也需對應流量；db 其餘匹配 deny。矩陣：app→Internet allow（NAT+IGW），Internet→app direct deny，app→db allow，db→Internet deny（無 default route）。正式多 AZ 部署須考慮每 AZ NAT 與成本；私網服務可改 endpoint。

## 掌握程度檢查答案

1. 不一定，可能經公開 LB 或 proxy 間接可達。2. NACL 無狀態，回程目的為發起端 ephemeral port。3. 否，還需要路由/轉送與 NACL。
