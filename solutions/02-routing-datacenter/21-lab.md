# Lab 21｜參考解答：網路架構：HA、故障域與容量

## 參考實作與驗證

在任意工作目錄儲存為 `lab21.py`，執行 `python3 lab21.py`。以下獨立程式含行為斷言。驗證環境：Linux、Python 3.12.16；已實際執行，斷言通過。

```python
def assess(links,access=100,demand=72):
    domains=sorted({domain for domain,_ in links})
    results={}
    for fail in [None]+domains:
        capacity=sum(g for domain,g in links if domain!=fail)
        results[fail]=(capacity,access/capacity if capacity else float("inf"),
                       capacity>=demand)
    return results

A=assess([("S1",40),("S2",40)])
B=assess([("S1",40),("S2",40),("S3",40)])
C=assess([("S1",100),("S1",100)])
D=assess([("S1",100),("S2",100)])
assert A[None]==(80,1.25,True) and A["S1"]==(40,2.5,False)
assert B[None][0]==120 and all(v[0]==80 and v[2] for k,v in B.items() if k)
assert C["S1"]==(0,float("inf"),False) and C[None][0]==200
assert D["S1"]==(100,1.0,True) and D["S2"]==D["S1"]
for name,r in zip("ABCD",(A,B,C,D)): print(name,r)
print("PASS: normal, domain failure, capacity target")
```

本次輸出：

```text
A {None: (80, 1.25, True), 'S1': (40, 2.5, False), 'S2': (40, 2.5, False)}
B {None: (120, 0.8333333333333334, True), 'S1': (80, 1.25, True), 'S2': (80, 1.25, True), 'S3': (80, 1.25, True)}
C {None: (200, 0.5, True), 'S1': (0, inf, False)}
D {None: (200, 0.5, True), 'S1': (100, 1.0, True), 'S2': (100, 1.0, True)}
PASS: normal, domain failure, capacity target
```

## 設計理由、替代方案、取捨與常見錯誤
B/D 都是理論可行：D 的 N+1 後 100G 餘裕高於 B 的 80G，但可能成本、埠與光模組不同。B 三 spine 單鏈路較低速，提供較多 ECMP member；單 flow 受 40G 限制。選 D 作候選並要求不同 spine 及真正獨立的電源/路徑。至少再驗證：(1) leaf failure 若 endpoint single-homed 仍中斷，須設計雙歸屬；(2) ECMP elephant flow/hashing 偏斜造成局部壅塞，測各 link utilization、per-flow throughput、loss 與 p95/p99 latency；(3) failover 時窗要量測，不只 steady state。另一種策略是放寬故障模式的 SLA、讓 workload 降載，但須明確和服務 SLO 一致。共同電源可用 failure domain 的集合模型，一次排除受影響的所有 links。常見錯誤：將冗餘 link 數當可用性、混淆容量目標與 oversub ratio、只看管理介面可達。

## 掌握程度檢查答案
1. 否。剩餘容量 40G < 72G，連通性不代表承載能力或 SLO。
2. 若單流 hash pinning，B 上限 40G，D 的 member 上限 100G；實際仍看路徑及端點瓶頸。
3. 將共同電源當另一個 failure scenario，移除該電源影響的所有 links/spines，再重新計算剩餘 capacity；不能只逐 link 排除。
