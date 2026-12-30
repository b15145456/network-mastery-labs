# Lab 46｜網路自動化與組態漂移

**目標**：以 desired/observed state 差異生成可重複執行的變更計畫

**先備**：Lab 14、17。建議 45–90 分鐘；已能回答末尾問題且說明原因，可跳過。

## 學習教材

網路自動化應先觀察、比對、產生 plan、驗證變更後狀態，而非重複盲寫。NETCONF 提供結構化組態 RPC（裝置 capability 可能支援 candidate、confirmed commit），YANG 定義資料模型，RESTCONF 可透過 HTTP 存取 YANG 資料。gNMI 用 gRPC 讀寫與 telemetry 訂閱，實際 path/models 依實作。JSON/YAML 的文字順序不一定代表語義差異；路由可正規化成 prefix→next hop，ACL 順序則可能影響語義。獨立例：desired {sw1: vlan20, sw2:vlan30}，observed {sw1:vlan20, sw2:vlan40}，最小 plan 為修改 sw2；再次 reconcile 應為空。正式網路需 dry-run、權限限制、前置驗證、回滾與審計。

## 實作任務與驗收

以 Python 實作 route plan(desired, observed)，傳回新增/修改/移除項目，輸入為 prefix→next-hop map。案例：desired 10.1.0.0/16→192.0.2.1、10.2.0.0/16→192.0.2.2；observed 10.1.0.0/16→192.0.2.9、10.3.0.0/16→192.0.2.3。驗收三種變更、相同 state 零變更、不修改輸入；明確聲明僅移除受管理 prefix。解釋若發現 default route 不在 desired，為何不得直接刪除。

## 掌握程度檢查

1. 文字排序不同但 route map 相同，是否要寫入？
2. 如何避免刪除其他團隊管理路由？
3. candidate 與 confirmed commit 有何工程價值？

## 參考資料

[RFC 6241 NETCONF](https://www.rfc-editor.org/rfc/rfc6241) · [RFC 7950 YANG](https://www.rfc-editor.org/rfc/rfc7950) · [gNMI](https://github.com/openconfig/reference/blob/master/rpc/gnmi/gnmi-specification.md)

**驗證狀態**：已執行：Python 3.12.16 route plan assertions；未操作真實網路設備。

[參考解答（完成後開啟）](../../solutions/06-cloud-hybrid/46-lab.md)
