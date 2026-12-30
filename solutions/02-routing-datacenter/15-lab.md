# Lab 15｜參考解答：OSPF：Link-state 與收斂

## 參考實作與驗證

在任意工作目錄儲存為 `lab15.py`，執行 `python3 lab15.py`。以下獨立程式含行為斷言。驗證環境：Linux、Python 3.12.16；已實際執行，斷言通過。

```python
import heapq

def spf(edges,start,end):
    dist,paths = {start:0},{start:[start]}
    q = [(0,start)]
    while q:
        d,node = heapq.heappop(q)
        if d != dist[node]: continue
        for a,b,w in edges:
            if node not in (a,b): continue
            nxt = b if a == node else a
            if d+w < dist.get(nxt,float("inf")):
                dist[nxt] = d+w
                paths[nxt] = paths[node] + [nxt]
                heapq.heappush(q,(d+w,nxt))
    return (paths[end],dist[end]) if end in dist else None

full = [("A","B",10),("B","C",10),("A","C",50),("C","D",5)]
before = spf(full,"A","D")
after = spf([e for e in full if e[:2]!=("B","C")],"A","D")
island = spf([full[0],full[3]],"A","D")
assert before == (["A","B","C","D"],25)
assert after == (["A","C","D"],55)
assert island is None and spf(full,"A","D")==before
print(before,after,island)
print("PASS: SPF snapshot failover and recovery")
```

本次輸出：

```text
(['A', 'B', 'C', 'D'], 25) (['A', 'C', 'D'], 55) None
PASS: SPF snapshot failover and recovery
```

## 設計理由、替代方案、取捨與常見錯誤
保存 LSDB snapshot 且重新計算可避免 stale path。也可用 BFS，但僅對所有 edge weight 相等的圖成立。OSPF 真實 LSA 包含更多資訊，本模型不模擬 DR/BDR、flooding、LSA age、區域邊界及 timers。常見錯誤：把最短 hop count 當成最低 cost、將收斂等同鄰居 Full。

## 掌握程度檢查答案
1. 走 A-C-D，55 小於 A-B-C-D 的 75。
2. 不保證。鄰接只說明 OSPF 建立；FIB、資料平面、回程、ACL 及服務本身仍可能失效。
3. 鄰居從 Full 轉變的時間、Hello/dead 設定、LSA 新版本/序號和路由下一跳/安裝時間，分別觀察偵測、LSDB、SPF/FIB。


## 實機參考：FRR / containerlab

需獨立 Linux VM、Docker、支援 `kind: frr` 的 containerlab，以及 FRRouting image `quay.io/frrouting/frr:containerlab-10.7.1`。建立全新工作目錄（不得操作正式環境路由）；FRR 的資料介面是 eth1 起，eth0 為管理面，不納入實驗。以下是依官方 [containerlab FRR kind 文件](https://containerlab.dev/manual/kinds/frr/) 寫成的設備操作範例。此執行環境沒有 Docker、containerlab 及 CAP_NET_ADMIN，因此本段**未驗證**，版本是指定目標而非實測。YAML 解析、Bash 語法與內嵌設定檔產生程式已檢查通過；未啟動 FRR。前面的 Python 模型已實際驗證。若 `kind: frr` 尚未支援，先按官方文件安裝相容版本。所有命令僅在自己的隔離 VM 執行。

在新工作目錄建立 `clab.yml`：

```yaml
name: ospfmicro
topology:
  defaults:
    kind: frr
    image: quay.io/frrouting/frr:containerlab-10.7.1
    daemons: [ospfd]
  nodes:
    a: {startup-config: a.conf}
    b: {startup-config: b.conf}
    c: {startup-config: c.conf}
  links:
    - endpoints: ["a:eth1", "b:eth1"]
    - endpoints: ["b:eth2", "c:eth1"]
    - endpoints: ["a:eth2", "c:eth2"]
```

可用以下 Bash 產生三份 config，或照此結果自行寫：

```bash
python3 - <<'PYCONF'
from pathlib import Path
data = {
"a": ("1.1.1.1",[("eth1","10.15.1.1/30",10),("eth2","10.15.3.1/30",50)]),
"b": ("2.2.2.2",[("eth1","10.15.1.2/30",10),("eth2","10.15.2.1/30",10)]),
"c": ("3.3.3.3",[("eth1","10.15.2.2/30",10),("eth2","10.15.3.2/30",50)])}
for node,(rid,links) in data.items():
    cfg = ["frr defaults traditional", "router ospf", f" ospf router-id {rid}", "!"]
    for iface,ip,cost in links:
        cfg += [f"interface {iface}", f" ip address {ip}", " ip ospf area 0",
                " ip ospf network point-to-point", f" ip ospf cost {cost}", "!"]
    if node=="c":
        cfg += ["interface lo", " ip address 198.51.100.3/32", " ip ospf area 0", "!"]
    Path(f"{node}.conf").write_text("\n".join(cfg)+"\n")
PYCONF
sudo containerlab deploy -t clab.yml
sudo docker exec clab-ospfmicro-a vtysh -c 'show ip ospf neighbor'
sudo docker exec clab-ospfmicro-a vtysh -c 'show ip ospf database'
sudo docker exec clab-ospfmicro-a vtysh -c 'show ip route 198.51.100.3/32'
```

等鄰接 Full，預期 next hop 10.15.1.2；loopback cost 另計。故障測試：

```bash
sudo docker exec clab-ospfmicro-b ip link set eth2 down
sudo docker exec clab-ospfmicro-a vtysh -c 'show ip ospf database'
sudo docker exec clab-ospfmicro-a vtysh -c 'show ip route 198.51.100.3/32'
# 等 LSA 與路由更新後再檢查，比較 next hop 變成 10.15.3.2。
sudo docker exec clab-ospfmicro-b ip link set eth2 up
# 待收斂後應恢復 10.15.1.2。
sudo docker exec clab-ospfmicro-a vtysh -c 'show ip route 198.51.100.3/32'
sudo containerlab destroy -t clab.yml --cleanup
```
