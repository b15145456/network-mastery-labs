# Lab 16｜BGP：鄰接與路由傳播

## 學習目標
能從 BGP session、AS_PATH 與 withdrawn route 診斷跨 AS 路由傳播；先備：[Lab 14](../14-lab/README.md) 選路。

環境：Python 3.12（只用標準函式庫）；不需 root。此模型是可觀察的控制或資料平面抽象，並不是完整網路設備模擬器。建議先做文末的掌握程度檢查。

## 學習教材
BGP 透過 TCP/179 交換前綴及 path attributes。鄰居需可達、remote ASN 正確，完成 OPEN/KEEPALIVE 才到 Established；Established 只是能交換 UPDATE。eBGP 宣告路由通常將本地 ASN prepend 至 AS_PATH；接收端發現自己的 ASN 在 AS_PATH 內通常拒絕此路由，避免 AS-level loop。BGP 宣告不是任意 IP 存在即可：FRR `network` 預設要求同 prefix 的本地 RIB route（版本設定可異）。prefix 被撤回或 session 失效後，peer 需刪除該 path，並在有替代 path 時重新選擇。FRR eBGP policy requirement 可能讓 Established 的 peer 仍收不到 route，下一個 Lab 完整介紹政策。

獨立例：65110 宣告 192.0.2.0/24（本地 AS_PATH 空），傳至 65120 變為 [65110]，再由 65120 傳至 65130 變為 [65120,65110]。若回傳至 65110 會被拒絕。若 ASN 或 TCP 連線設定有誤，不會建立 session；若 session 正常而路由沒出現，檢查 origin prefix、policy、next hop。

模型中的輸出用 list of int 表示 AS_PATH；session 是可達及兩端 ASN 設定相符的布林值，不模擬 FSM transition/timers。以事件移除 route 程式模擬 withdrawal；切勿將它當真實 BGP implementation。

## 實作任務
三台邏輯 router 65001↔65002↔65003。65001 擁有本地 prefix 198.51.100.0/24。實作可觀察的 route propagation 模型，每次廣告檢查 session 條件與接收 AS loop rejection。先輸出正常路徑，再分別模擬設定錯誤、loop 與 prefix withdrawal。

驗收：
- 兩段正常 session 下，65002 收到 [65001]，65003 收到 [65002,65001]。
- 65003 回傳這條 path 給 65001 時遭 loop rejection。
- 65002 對 65003 remote ASN 設成 65004 時，第二段未建立、65003 無路由。
- 兩段 session Established 但起源 prefix 從本地 RIB 移除後，65003 不再有此路由；session 可以仍正常。

### 實機補充：FRR BGP 直鏈
環境同 Lab 15，三台 router A、B、C 以兩條獨立 /30 連接，各設一個 ASN。FRR `router bgp ASN` 設本地 ASN，`bgp router-id` 設 router ID，`neighbor IP remote-as ASN` 設對端，`address-family ipv4 unicast` 下 `neighbor IP activate`、`network prefix` 宣告本地已存在 exact prefix。獨立例：router 65101 連 192.0.2.2 (AS65102)，用 `neighbor 192.0.2.2 remote-as 65102`；路由檢查 `show bgp ipv4 unicast summary`、`show bgp ipv4 unicast PREFIX`、`show ip route PREFIX`。本隔離 Lab 可用 `no bgp ebgp-requires-policy` 以單純觀察傳播；此設定不適用正式環境。

任務：三台 ASN 65001/65002/65003，A 宣告 loopback 198.51.100.1/32；取得 C 的 Established、AS_PATH [65002,65001] 證據。A 移除該 loopback address 時，C 路由消失，但 B-C session 可仍在 Established。設備操作未在教材產生環境執行。

## 掌握程度檢查
1. Established 的 peer 看不到期待的 prefix，可以先判斷對端故障嗎？列出兩種其他原因。
2. AS_PATH 為 [65013,65012] 的 route 送至 AS65012，接收端應怎麼做？
3. BGP session 是否靠 TCP 保證 prefix 永遠有效？withdraw 與 session down 有何不同？

## 官方閱讀資源
- [RFC 4271：BGP-4](https://www.rfc-editor.org/rfc/rfc4271.html)
- [FRRouting 10.4 BGP](https://docs.frrouting.org/en/stable-10.4/bgp.html)

[參考解答（完成後再看）](../../solutions/02-routing-datacenter/16-lab.md)
