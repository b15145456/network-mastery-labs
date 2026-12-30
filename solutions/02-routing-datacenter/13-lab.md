# Lab 13｜參考解答：L2 備援：STP 與 LACP

## 參考實作與驗證

在任意工作目錄儲存為 `lab13.py`，執行 `python3 lab13.py`。以下獨立程式含行為斷言。驗證環境：Linux、Python 3.12.16；已實際執行，斷言通過。

```python
import heapq

def bundle(members, minimum):
    return (members * 10, members >= minimum and members > 0)

def tree(ids, edges):
    root = min(ids, key=ids.get)
    d, parent = {root: 0}, {}
    q = [(0, root)]
    while q:
        cost, node = heapq.heappop(q)
        if cost != d[node]: continue
        for a,b,w in edges:
            if node not in (a,b): continue
            peer = b if node == a else a
            nxt = cost + w
            if nxt < d.get(peer,float("inf")):
                d[peer],parent[peer] = nxt,node
                heapq.heappush(q,(nxt,peer))
    if len(d) != len(ids): raise ValueError("disconnected")
    used = {frozenset((a,b)) for a,b in parent.items()}
    blocked = [(a,b, max((a,b),key=d.get)) for a,b,w in edges
               if frozenset((a,b)) not in used]
    return root,d,blocked

ids = {"R":10,"S":20,"T":30}
edges = [("R","S",4),("R","T",8),("S","T",5)]
assert tree(ids,edges) == ("R",{"R":0,"S":4,"T":8},[("S","T","T")])
assert tree(ids,[edges[0],edges[2]]) == ("R",{"R":0,"S":4,"T":9},[])
assert bundle(2,1)==(20,True) and bundle(1,1)==(10,True)
assert bundle(1,2)==(10,False) and bundle(0,1)==(0,False)
try: tree(ids,[edges[0]])
except ValueError as e: assert str(e)=="disconnected"
else: raise AssertionError("missing disconnected signal")
print("PASS: forwarding tree, failure, bundle, disconnected")
```

本次輸出：

```text
PASS: forwarding tree, failure, bundle, disconnected
```

## 設計理由、替代方案、取捨與常見錯誤
使用距離而不是節點列舉順序決定 path；剩餘冗餘邊比較 root path cost 決定哪端阻擋（僅本題無平手條件）。模型中 bundle 回傳 physical active capacity 及 logical up 狀態，若門檻未達後者為 false，不能把容量算進拓樸。另一方案是只取有向樹，但無法保留故障前 redundant edge 的證據。真實設備可查 `bridge link`、`cat /proc/net/bonding/bond0`；未在本環境驗證設備操作。常見錯誤：把 STP cost 視為實體吞吐量、把 blocked port 解讀為線路斷開、將 bond aggregate capacity 當單 flow capacity。

## 掌握程度檢查答案
1. 門檻一可以經 T-S-R，容量 10G、成本 9；門檻二則 bundle down 且 R-T 已斷，T 孤立。
2. Bundle 向 STP 呈現一個邏輯 link；拆開會成為兩條 topology edge，STP 可能阻擋其中一個。
3. 不會。若雜湊按 flow pinning，一條成員只有 10G；多 flow 才可能分散而累加容量。
