# Lab 17｜BGP：路由政策與主備失效

## 學習目標
能用明確 prefix policy 和 local preference 安排主備路徑及驗證 failover；先備：[Lab 16](../16-lab/README.md)。

環境：Python 3.12（只用標準函式庫）；不需 root。此模型是可觀察的控制或資料平面抽象，並不是完整網路設備模擬器。建議先做文末的掌握程度檢查。

## 學習教材
BGP 不是所有路由自動互相接受。import policy 決定哪些收到的前綴可接受與如何改寫 attributes，export policy 決定哪些可發送。允許明確 prefix 比「接受所有」更可控，prefix length 也應明確；允許 /24 預設不代表 /25 一併允許。FRR route-map 依 sequence 評估，符合 permit 可採用 set local-preference；沒有任何匹配 permit 時預設拒絕。eBGP edge 需檢查雙向 policy（RFC 8212 預設拒絕原則）。LOCAL_PREF 是 AS 內部偏好，數值越大越優先，不傳給一般外部 eBGP 鄰居；不是設定 link speed。AS_PATH 長度是 BGP 選路的另一因素，只有在較高優先條件（例如 FRR weight、local preference）一致時才相關。本 Lab 固定其他條件且 next-hop 均可達。

獨立例：接收 192.0.2.0/24，Transit-X local-pref 80、Transit-Y 120，Y 即使 AS_PATH 較長仍優先；Y session down 則改 X。若 X 送出 192.0.2.128/25 且 policy 只接受 exact /24，拒絕它，不可讓更細 prefix 以 LPM 劫持流量。清楚區分：先 BGP 選每個 prefix 的 route，再 FIB LPM；詳 [Lab 14](../14-lab/README.md)。

## 實作任務
設計 import policy 模型。允許的 exact prefix 只有 203.0.113.0/24。Transit P 為 primary、Transit Q backup；P local preference 200，Q 為 100。兩者均提供允許路由；P AS path 長度 3、Q 長度 1。P 另送 203.0.113.128/25，Q 另送 default route。模擬 session/route 撤回與恢復。

驗收：
- 只接受 203.0.113.0/24；/25 與 /0 不出現在可用 route。
- 兩者存在時選 P（即使 path 較長）；撤回 P 時選 Q；兩者皆不存在回報 unreachable；恢復正常重新選 P。
- 僅收到未授權 prefix 時不能產生有效路由。
- 說明 export 應拒絕轉送對方學到的 route（除非明確要作 transit）。

### 實機補充：FRR import/export policy
使用 [Lab 16](../16-lab/README.md) 的配置知識，不需關閉 `ebgp-requires-policy`。FRR `ip prefix-list NAME seq 10 permit PREFIX`（無 le/ge 時為 exact），`route-map POLICY permit 10` 搭配 `match ip address prefix-list NAME` 與 `set local-preference 150`；在 `address-family ipv4 unicast` 下使用 `neighbor IP route-map POLICY in` 或 `out`，沒有命中 permit 的路徑拒絕。一個獨立例是讓客戶 C 只接受 192.0.2.1/32、出口拒絕其他路由。

任務：在客戶 E (ASN 65000) 分別連兩台供應商 P(65101)、Q(65102)，各宣告 203.0.113.1/32；P 加宣告 203.0.113.2/32，Q 加宣告 203.0.113.3/32。E 只允許 .1/32、local-pref P=200 Q=100、出口全部 deny；兩供應商也以 explicit policy 控制出口與入口。使用 `show bgp ipv4 unicast` 觀察 best path；P link down 後應選 Q，其他 prefix 不得出現。設備操作未在教材產生環境執行。

## 掌握程度檢查
1. 若 P 的 LOCAL_PREF 降到 50，哪條取得優先？
2. 為什麼「允許整個 /24，包含所有更細子網」是不同的安全政策？
3. 只套 import route-map 能防止 transit route leak 嗎？

## 官方閱讀資源
- [RFC 8212：無明確 policy 的 eBGP 預設行為](https://www.rfc-editor.org/rfc/rfc8212.html)
- [FRRouting 10.4 Route Maps](https://docs.frrouting.org/en/stable-10.4/routemap.html)
- [FRRouting 10.4 BGP route selection](https://docs.frrouting.org/en/stable-10.4/bgp.html)

[參考解答（完成後再看）](../../solutions/02-routing-datacenter/17-lab.md)
