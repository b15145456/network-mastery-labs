# Lab 17｜參考解答：BGP：路由政策與主備失效

## 參考實作與驗證

在任意工作目錄儲存為 `lab17.py`，執行 `python3 lab17.py`。以下獨立程式含行為斷言。驗證環境：Linux、Python 3.12.16；已實際執行，斷言通過。

```python
from ipaddress import ip_network

allowed = ip_network("203.0.113.0/24")
pref = {"P":200,"Q":100}

def import_routes(records, down=frozenset()):
    return [(peer,prefix,list(path),pref[peer]) for peer,prefix,path in records
            if peer in pref and peer not in down and ip_network(prefix)==allowed]

def best(records, down=frozenset()):
    paths = import_routes(records,down)
    if not paths: return None
    return min(paths,key=lambda r:(-r[3],len(r[2]),r[0]))[0]

records = [("P","203.0.113.0/24",[65101,65111,65112]),
           ("Q","203.0.113.0/24",[65102]),
           ("P","203.0.113.128/25",[65101]),
           ("Q","0.0.0.0/0",[65102])]
assert len(import_routes(records))==2
assert best(records)=="P"
assert best(records,{"P"})=="Q"
assert best(records,{"P","Q"}) is None
assert best(records[2:]) is None and best(records)=="P"
print(import_routes(records))
print("PASS: exact-prefix filtering, local-pref, failover, recovery")
```

本次輸出：

```text
[('P', '203.0.113.0/24', [65101, 65111, 65112], 200), ('Q', '203.0.113.0/24', [65102], 100)]
PASS: exact-prefix filtering, local-pref, failover, recovery
```

## 設計理由、替代方案、取捨與常見錯誤
用解析後的 network 做 exact comparison，而不是字串前綴。BGP 路徑 tuple 以 -LOCAL_PREF、path length、名稱排序；名稱作可重現的模型 tie-breaker，不代表真正 FRR 完整決策。替代方案可以使用 AS path prepend 影響 external incoming traffic，但不取代 local preference 的本 AS egress policy。常見錯誤：允許 /24 卻無意設定 le 32，或只限制 import 造成 unintended transit。出口應只宣告本 AS 有權輸出的 prefix，明確 deny 其他路由；這裡沒有 transit 授權。

## 掌握程度檢查答案
1. Q 的 100 大於 P 的 50，在其他較高優先條件相同下選 Q。
2. 更長 prefix 可在 FIB 蓋掉 /24 的路徑，允許時應有更精確的授權。
3. 不能。import 只保護收到的內容；要避免轉宣客戶/供應商路由需獨立 export policy。


## 實機參考：FRR / containerlab

需獨立 Linux VM、Docker、支援 `kind: frr` 的 containerlab，以及 FRRouting image `quay.io/frrouting/frr:containerlab-10.7.1`。建立全新工作目錄（不得操作正式環境路由）；FRR 的資料介面是 eth1 起，eth0 為管理面，不納入實驗。以下是依官方 [containerlab FRR kind 文件](https://containerlab.dev/manual/kinds/frr/) 寫成的設備操作範例。此執行環境沒有 Docker、containerlab 及 CAP_NET_ADMIN，因此本段**未驗證**，版本是指定目標而非實測。YAML 解析、Bash 語法與內嵌設定檔產生程式已檢查通過；未啟動 FRR。前面的 Python 模型已實際驗證。若 `kind: frr` 尚未支援，先按官方文件安裝相容版本。所有命令僅在自己的隔離 VM 執行。

`clab.yml`：

```yaml
name: policymicro
topology:
  defaults:
    kind: frr
    image: quay.io/frrouting/frr:containerlab-10.7.1
    daemons: [bgpd]
  nodes:
    e: {startup-config: e.conf}
    p: {startup-config: p.conf}
    q: {startup-config: q.conf}
  links:
    - endpoints: ["e:eth1", "p:eth1"]
    - endpoints: ["e:eth2", "q:eth1"]
```

`e.conf`:

```text
frr defaults traditional
interface eth1
 ip address 10.17.1.1/30
!
interface eth2
 ip address 10.17.2.1/30
!
ip prefix-list ALLOW seq 10 permit 203.0.113.1/32
route-map PRIMARY permit 10
 match ip address prefix-list ALLOW
 set local-preference 200
!
route-map BACKUP permit 10
 match ip address prefix-list ALLOW
 set local-preference 100
!
route-map DENY deny 10
!
router bgp 65000
 bgp router-id 3.3.3.3
 neighbor 10.17.1.2 remote-as 65101
 neighbor 10.17.2.2 remote-as 65102
 address-family ipv4 unicast
  neighbor 10.17.1.2 activate
  neighbor 10.17.2.2 activate
  neighbor 10.17.1.2 route-map PRIMARY in
  neighbor 10.17.2.2 route-map BACKUP in
  neighbor 10.17.1.2 route-map DENY out
  neighbor 10.17.2.2 route-map DENY out
 exit-address-family
!
```

供應商用以下 Bash/Python 產生設定檔：

```bash
python3 - <<'PYCONF'
from pathlib import Path
for name,asn,i,extra,rid in [("p",65101,1,2,"1.1.1.1"),("q",65102,2,3,"2.2.2.2")]:
    txt=f'''frr defaults traditional
interface eth1
 ip address 10.17.{i}.2/30
!
interface lo
 ip address 203.0.113.1/32
 ip address 203.0.113.{extra}/32
!
ip prefix-list OWN seq 10 permit 203.0.113.1/32
ip prefix-list OWN seq 20 permit 203.0.113.{extra}/32
route-map EXPORT permit 10
 match ip address prefix-list OWN
!
route-map DENY deny 10
!
router bgp {asn}
 bgp router-id {rid}
 neighbor 10.17.{i}.1 remote-as 65000
 address-family ipv4 unicast
  network 203.0.113.1/32
  network 203.0.113.{extra}/32
  neighbor 10.17.{i}.1 activate
  neighbor 10.17.{i}.1 route-map DENY in
  neighbor 10.17.{i}.1 route-map EXPORT out
 exit-address-family
!
'''
    Path(f"{name}.conf").write_text(txt)
PYCONF
sudo containerlab deploy -t clab.yml
sudo docker exec clab-policymicro-e vtysh -c 'show bgp ipv4 unicast'
# 203.0.113.1/32 的 best path 經 P；不可有 .2/32 或 .3/32。
sudo docker exec clab-policymicro-e ip link set eth1 down
# 等 session/next-hop 收斂，best path 改 Q。
sudo docker exec clab-policymicro-e vtysh -c 'show bgp ipv4 unicast'
sudo containerlab destroy -t clab.yml --cleanup
```
