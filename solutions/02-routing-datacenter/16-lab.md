# Lab 16｜參考解答：BGP：鄰接與路由傳播

## 參考實作與驗證

在任意工作目錄儲存為 `lab16.py`，執行 `python3 lab16.py`。以下獨立程式含行為斷言。驗證環境：Linux、Python 3.12.16；已實際執行，斷言通過。

```python
def session(a,b,expect_a,expect_b,reachable=True):
    return reachable and expect_a==b and expect_b==a

def advertise(sender, receiver, path, established):
    if not established or path is None: return None
    out = [sender]+path
    return None if receiver in out else out

def chain(origin_present=True,remote_2=65003):
    s12 = session(65001,65002,65002,65001)
    s23 = session(65002,65003,remote_2,65002)
    p2 = advertise(65001,65002,[] if origin_present else None,s12)
    p3 = advertise(65002,65003,p2,s23)
    return s12,s23,p2,p3

normal = chain()
assert normal == (True,True,[65001],[65002,65001])
assert advertise(65003,65001,normal[3],True) is None
assert chain(remote_2=65004)==(True,False,[65001],None)
assert chain(origin_present=False)==(True,True,None,None)
assert not session(65001,65002,65002,65001,reachable=False)
print(normal)
print("PASS: propagation, AS-loop rejection, wrong ASN, withdrawal")
```

本次輸出：

```text
(True, True, [65001], [65002, 65001])
PASS: propagation, AS-loop rejection, wrong ASN, withdrawal
```

## 設計理由、替代方案、取捨與常見錯誤
每一段都重新確認 session 和路由存在；不存在由 None 表示，不得用空 list 表示，因空 AS_PATH 代表本地起源。替代用事件佇列保留每筆 UPDATE 歷程，但本任務只要求收斂後 path 與 withdrawal。常見錯誤：BGP 路徑與 traceroute 當成相同 hop list、將 Established 當成 route 成功、把 receiver ASN 插入 AS_PATH。真實 BGP 還有 next-hop、RIB policy、loop exception 與 graceful restart 等，未在此模型實作。

## 掌握程度檢查答案
1. 可能沒有相同 prefix 的 RIB route 供 `network` 宣告，或被 route-map/prefix-list 拒絕；亦可能 next-hop 無法解析。
2. 預設拒絕因自己的 ASN 已出現在 path。
3. 不會。TCP 保證 byte stream 交付；withdraw 撤回特定 NLRI，session 仍可維持。session down 一般令該 peer 整組路徑失效（graceful restart 等例外需另評估）。


## 實機參考：FRR / containerlab

需獨立 Linux VM、Docker、支援 `kind: frr` 的 containerlab，以及 FRRouting image `quay.io/frrouting/frr:containerlab-10.7.1`。建立全新工作目錄（不得操作正式環境路由）；FRR 的資料介面是 eth1 起，eth0 為管理面，不納入實驗。以下是依官方 [containerlab FRR kind 文件](https://containerlab.dev/manual/kinds/frr/) 寫成的設備操作範例。此執行環境沒有 Docker、containerlab 及 CAP_NET_ADMIN，因此本段**未驗證**，版本是指定目標而非實測。YAML 解析、Bash 語法與內嵌設定檔產生程式已檢查通過；未啟動 FRR。前面的 Python 模型已實際驗證。若 `kind: frr` 尚未支援，先按官方文件安裝相容版本。所有命令僅在自己的隔離 VM 執行。

`clab.yml`:

```yaml
name: bgpmicro
topology:
  defaults:
    kind: frr
    image: quay.io/frrouting/frr:containerlab-10.7.1
    daemons: [bgpd]
  nodes:
    a: {startup-config: a.conf}
    b: {startup-config: b.conf}
    c: {startup-config: c.conf}
  links:
    - endpoints: ["a:eth1", "b:eth1"]
    - endpoints: ["b:eth2", "c:eth1"]
```

```bash
python3 - <<'PYCONF'
from pathlib import Path
data = {
"a":(65001,"1.1.1.1",[("eth1","10.16.1.1/30")],[("10.16.1.2",65002)]),
"b":(65002,"2.2.2.2",[("eth1","10.16.1.2/30"),("eth2","10.16.2.1/30")],[("10.16.1.1",65001),("10.16.2.2",65003)]),
"c":(65003,"3.3.3.3",[("eth1","10.16.2.2/30")],[("10.16.2.1",65002)])}
for name,(asn,rid,ifaces,peers) in data.items():
    cfg=["frr defaults traditional"]
    for dev,ip in ifaces:
        cfg += [f"interface {dev}",f" ip address {ip}","!"]
    if name=="a": cfg += ["interface lo"," ip address 198.51.100.1/32","!"]
    cfg += [f"router bgp {asn}",f" bgp router-id {rid}"," no bgp ebgp-requires-policy"]
    cfg += [f" neighbor {ip} remote-as {other}" for ip,other in peers]
    cfg += [" address-family ipv4 unicast"]
    cfg += [f"  neighbor {ip} activate" for ip,_ in peers]
    if name=="a": cfg += ["  network 198.51.100.1/32"]
    cfg += [" exit-address-family","!"]
    Path(f"{name}.conf").write_text("\n".join(cfg)+"\n")
PYCONF
sudo containerlab deploy -t clab.yml
sudo docker exec clab-bgpmicro-c vtysh -c 'show bgp ipv4 unicast summary'
sudo docker exec clab-bgpmicro-c vtysh -c 'show bgp ipv4 unicast 198.51.100.1/32'
sudo docker exec clab-bgpmicro-a vtysh -c 'configure terminal'   -c 'interface lo' -c 'no ip address 198.51.100.1/32'
# 等 BGP 更新，再確認 C route 不存在，peer session 仍 established。
sudo docker exec clab-bgpmicro-c vtysh -c 'show bgp ipv4 unicast summary'
sudo docker exec clab-bgpmicro-c vtysh -c 'show bgp ipv4 unicast 198.51.100.1/32'
sudo containerlab destroy -t clab.yml --cleanup
```
