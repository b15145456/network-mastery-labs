# Lab 20｜參考解答：RDMA / RoCE：壅塞與 QoS

## 參考實作與驗證

在任意工作目錄儲存為 `lab20.py`，執行 `python3 lab20.py`。以下獨立程式含行為斷言。驗證環境：Linux、Python 3.12.16；已實際執行，斷言通過。

```python
class Queue:
    def __init__(self):
        self.depth=0
        self.paused=False
    def step(self,ingress=0,egress=0):
        if min(ingress,egress)<0: raise ValueError("negative traffic")
        offered=self.depth+ingress
        drop=max(0,offered-120)
        self.depth=max(0,min(offered,120)-egress)
        mark=self.depth>=50
        transition=None
        if not self.paused and self.depth>=90:
            self.paused=True
            transition="pause"
        elif self.paused and self.depth<=30:
            self.paused=False
            transition="resume"
        return self.depth,mark,self.paused,transition,drop

q=Queue()
assert q.step(60)==(60,True,False,None,0)
assert q.step(40)==(100,True,True,"pause",0)
assert q.step(35)==(120,True,True,None,15)
assert q.step(egress=75)==(45,False,True,None,0)
assert q.step(egress=20)==(25,False,False,"resume",0)
assert q.step(egress=100)==(0,False,False,None,0)
print("PASS: ECN signal, PFC hysteresis, headroom overflow, drain")
```

本次輸出：

```text
PASS: ECN signal, PFC hysteresis, headroom overflow, drain
```

## 設計理由、替代方案、取捨與常見錯誤
保留 paused state，使 transition 與狀態區分，且 pause/resume 使用 hysteresis。丟包量在 ingress 超過 queue capacity 時記錄；刻意未假定 pause 立即阻止所有已在途封包。替代方案是封包時間事件模擬，但更複雜且仍不能推演實體 RNIC timing。若有支援 RoCE 的實體設備，可唯讀查 `rdma link`、`ethtool -S <nic>`、`dcb pfc show dev <nic>` 以及交換器 queue counters（命名依裝置）；本環境無相關硬體，未驗證。常見錯誤：將 ECN count 視為 PFC 或 loss、只看平均 throughput 而忽略 queue/tail latency。

## 掌握程度檢查答案
1. ECN feedback 有延遲且 sender 調速需要時間，incast 或高負載仍可能把 queue 推至 PFC 門檻。
2. 否。pause 通知抵達鄰居前還可能有在途資料；headroom 不足會 overflow。
3. 壅塞可抑制無關流量、傳播至上游，甚至有 dependency cycle 而 deadlock；需分級、監控、確保設計不造成整體停擺。
