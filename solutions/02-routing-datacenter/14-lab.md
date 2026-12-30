# Lab 14｜參考解答：Routing：Longest Prefix Match 與 ECMP

## 參考實作與驗證

在任意工作目錄儲存為 `lab14.py`，執行 `python3 lab14.py`。以下獨立程式含行為斷言。驗證環境：Linux、Python 3.12.16；已實際執行，斷言通過。

```python
from ipaddress import ip_address, ip_network
from zlib import crc32

def lookup(routes, dst, flow):
    dst = ip_address(dst)
    candidates = [(ip_network(prefix),hop,cost) for prefix,hop,cost in routes
                  if dst in ip_network(prefix)]
    if not candidates: return None
    length = max(net.prefixlen for net,_,_ in candidates)
    matches = [(net,hop,cost) for net,hop,cost in candidates if net.prefixlen==length]
    min_cost = min(cost for _,_,cost in matches)
    hops = sorted({hop for _,hop,cost in matches if cost == min_cost})
    return str(matches[0][0]),hops,hops[crc32(flow.encode()) % len(hops)]

routes = [("0.0.0.0/0","D",1),("10.0.0.0/8","A",2),
          ("10.1.0.0/16","B",20),("10.1.0.0/16","C",20),
          ("10.1.0.0/16","X",30),("2001:db8::/32","V",5)]
get = lambda dst: lookup(routes,dst,"flow")
x = get("10.1.8.8")
assert x[:2] == ("10.1.0.0/16",["B","C"])
assert x == lookup(routes[::-1],"10.1.8.8","flow")
assert {lookup(routes,"10.1.8.8",str(i))[2] for i in range(100)} == {"B","C"}
assert get("10.2.0.1")[2] == "A" and get("203.0.113.5")[2] == "D"
assert get("2001:db8:1::1")[2] == "V" and get("2001:db9::1") is None
assert lookup([r for r in routes if r[1]!="B"],"10.1.8.8","flow") == ("10.1.0.0/16",["C"],"C")
assert lookup([],"10.1.8.8","flow") is None
print("PASS: LPM, IPv6, ECMP stability, failover, unreachable")
```

本次輸出：

```text
PASS: LPM, IPv6, ECMP stability, failover, unreachable
```

## 設計理由、替代方案、取捨與常見錯誤
LPM 比較長度在 metric 之前；相同長度且同時涵蓋目的的 canonical prefix 必相同。CRC32 不是安全雜湊，僅作示範；真實設備可採 resilient hashing 減少故障時 flow churn。替代用 prefix trie（大量路由更有效率）。常見錯誤：把 default route 的低 metric 當全域最佳、混合不同 address family、把 ECMP 視為 per-packet round-robin。真實查路徑可用 `ip route get ADDRESS`，實際核心 FIB/ECMP 未在此環境注入設定。

## 掌握程度檢查答案
1. 目的在 /16，LPM 的 prefix 精確度先於同 prefix metric。
2. 不知道；需實際流量、flow size、hash mapping、計數器，ECMP 不保證平均。
3. 若 hash 取模 N，成員數改變使取模結果可能全部重新映射；resilient hashing 可減少但不消除 churn。
