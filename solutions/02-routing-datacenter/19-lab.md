# Lab 19｜參考解答：EVPN：MAC/VTEP 控制平面

## 參考實作與驗證

在任意工作目錄儲存為 `lab19.py`，執行 `python3 lab19.py`。以下獨立程式含行為斷言。驗證環境：Linux、Python 3.12.16；已實際執行，斷言通過。

```python
rt = "65000:10100"
b2 = (2,rt,"192.0.2.2","02:00:00:00:00:ba")
b3 = (3,rt,"192.0.2.2",None)
c2 = (2,"65000:10200","192.0.2.3","02:00:00:00:00:ca")
c3 = (3,"65000:10200","192.0.2.3",None)

def install(routes, target, reachable):
    imported = [r for r in routes if r[1]==target]
    fdb = {mac:vtep for kind,_,vtep,mac in imported if kind==2}
    bum = {vtep for kind,_,vtep,mac in imported if kind==3}
    unusable = (set(fdb.values())|bum)-set(reachable)
    return imported,fdb,bum,unusable

routes = [b2,b3,c2,c3]
reachable = {"192.0.2.2","192.0.2.3"}
assert install(routes,rt,reachable) == (
    [b2,b3],{"02:00:00:00:00:ba":"192.0.2.2"},{"192.0.2.2"},set())
assert install([b3,c2,c3],rt,reachable)[1:3] == ({},{"192.0.2.2"})
assert install([c2,c3],rt,reachable) == ([],{},set(),set())
assert install(routes,rt,{"192.0.2.3"})[3] == {"192.0.2.2"}
assert install(routes,rt,{"192.0.2.3"})[0] == [b2,b3]
print("PASS: RT import, type 2/3 withdrawal, unresolved VTEP")
```

本次輸出：

```text
PASS: RT import, type 2/3 withdrawal, unresolved VTEP
```

## 設計理由、替代方案、取捨與常見錯誤
模型分開 imported route、所需 FDB、BUM 集合與 unusable next hop，不能把輸出的 FDB 欄位當作已經成功寫進 kernel。若 remote MAC 有多來源要引入 EVPN mobility sequence、選路與 DF，此模型刻意不含這些。替代是 static VXLAN flood list 與資料平面 learning；較少 control-plane 依賴，但大 scale 時泛洪、location 更新與運維更困難。常見錯誤：把 RT 與 VNI 數值當成必然相同、把 route type 3 當個別 MAC entry、將 BGP RIB 有路由等同 kernel FDB 安裝。

## 掌握程度檢查答案
1. 否。Type3 只提供 flooding membership，不能證明任意 MAC location；仍可能靠 BUM 觸發學習。
2. 不一定。查 MP-BGP EVPN RIB/RT, `show evpn vni` 與 kernel FDB，並獨立確認 VTEP underlay IP 可達、有正確 MTU。
3. 否。RD 僅區分 NLRI；RT import/export 才控制實際可見性。


## 實機參考：FRR / containerlab

需獨立 Linux VM、Docker、支援 `kind: frr` 的 containerlab，以及 FRRouting image `quay.io/frrouting/frr:containerlab-10.7.1`。建立全新工作目錄（不得操作正式環境路由）；FRR 的資料介面是 eth1 起，eth0 為管理面，不納入實驗。以下是依官方 [containerlab FRR kind 文件](https://containerlab.dev/manual/kinds/frr/) 寫成的設備操作範例。此執行環境沒有 Docker、containerlab 及 CAP_NET_ADMIN，因此本段**未驗證**，版本是指定目標而非實測。YAML 解析、Bash 語法與內嵌設定檔產生程式已檢查通過；未啟動 FRR。前面的 Python 模型已實際驗證。若 `kind: frr` 尚未支援，先按官方文件安裝相容版本。所有命令僅在自己的隔離 VM 執行。

`clab.yml`:

```yaml
name: evpnmicro
topology:
  nodes:
    l1:
      kind: frr
      image: quay.io/frrouting/frr:containerlab-10.7.1
      daemons: [bgpd]
      startup-config: l1.conf
    l2:
      kind: frr
      image: quay.io/frrouting/frr:containerlab-10.7.1
      daemons: [bgpd]
      startup-config: l2.conf
    h1: {kind: linux, image: alpine:3.20}
    h2: {kind: linux, image: alpine:3.20}
  links:
    - endpoints: ["l1:eth1", "l2:eth1"]
    - endpoints: ["l1:eth2", "h1:eth1"]
    - endpoints: ["l2:eth2", "h2:eth1"]
```

```bash
python3 - <<'PYCONF'
from pathlib import Path
for i in (1,2):
    peer=3-i
    txt=f'''frr defaults traditional
interface eth1
 ip address 192.0.2.{i}/30
!
router bgp 65000
 bgp router-id 192.0.2.{i}
 no bgp default ipv4-unicast
 neighbor 192.0.2.{peer} remote-as 65000
 address-family l2vpn evpn
  neighbor 192.0.2.{peer} activate
  advertise-all-vni
 exit-address-family
!
'''
    Path(f"l{i}.conf").write_text(txt)
PYCONF
sudo containerlab deploy -t clab.yml
for i in 1 2; do
  node=clab-evpnmicro-l$i
  sudo docker exec "$node" ip link add br0 type bridge
  sudo docker exec "$node" ip link add vx0 type vxlan id 10100 local 192.0.2.$i dev eth1 dstport 4789 nolearning
  sudo docker exec "$node" ip link set eth2 mtu 1450 master br0 up
  sudo docker exec "$node" ip link set vx0 mtu 1450 master br0 up
  sudo docker exec "$node" ip link set br0 mtu 1450 up
  sudo docker exec "clab-evpnmicro-h$i" ip addr add 10.19.0.$i/24 dev eth1
  sudo docker exec "clab-evpnmicro-h$i" ip link set eth1 mtu 1450 up
done
sudo docker exec clab-evpnmicro-l1 vtysh -c 'show bgp l2vpn evpn route'
sudo docker exec clab-evpnmicro-l1 vtysh -c 'show evpn vni'
# 待 type3 route 出現之後，觸發本地 host MAC learning
sudo docker exec clab-evpnmicro-h1 ping -c 3 -W 1 10.19.0.2
sudo docker exec clab-evpnmicro-l1 vtysh -c 'show bgp l2vpn evpn route'
sudo docker exec clab-evpnmicro-l1 bridge fdb show
sudo docker exec clab-evpnmicro-l2 vtysh -c 'configure terminal'   -c 'router bgp 65000' -c 'neighbor 192.0.2.1 shutdown'
# 等鄰居與相關路由失效後，再觀察 route/FDB 與 ping。
sudo docker exec clab-evpnmicro-l1 vtysh -c 'show bgp l2vpn evpn route'
sudo docker exec clab-evpnmicro-l1 bridge fdb show
sudo docker exec clab-evpnmicro-h1 ping -c 3 -W 1 10.19.0.2 || true
sudo containerlab destroy -t clab.yml --cleanup
```

兩 Leaf 同 AS、同 VNI，FRR 預設 auto-derived RT 在此可匹配；不同 AS 時需明確規劃 RT。若無 type3，先確認 BGP address family、underlay 及 zebra VNI discovery；若只有 type3，先觸發 access host 流量，再觀察 type2。此實驗僅 L2 VNI，未建立 L3 VNI 或 type5 路由。
