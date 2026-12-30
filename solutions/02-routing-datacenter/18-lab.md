# Lab 18｜參考解答：VXLAN：VTEP 封裝與隔離

## 參考實作與驗證

在任意工作目錄儲存為 `lab18.py`，執行 `python3 lab18.py`。以下獨立程式含行為斷言。驗證環境：Linux、Python 3.12.16；已實際執行，斷言通過。

```python
def encode(vni,frame):
    if not 0 <= vni <= 0xffffff or len(frame)<14:
        raise ValueError("invalid VNI or frame")
    return bytes([8,0,0,0])+vni.to_bytes(3,"big")+bytes([0])+frame

def receive(packet,expected):
    if len(packet)<22 or not (packet[0]&8):
        return None
    if int.from_bytes(packet[4:7],"big")!=expected: return None
    return packet[8:]

def max_inner_mtu(mtu, outer_v6=False):
    return mtu-(40 if outer_v6 else 20)-8-8-14

frame = bytes([1])*14+b"payload"
packet = encode(5000,frame)
assert packet[:8].hex(" ")=="08 00 00 00 00 13 88 00"
assert receive(packet,5000)==frame and receive(packet,5001) is None
assert receive(bytes([0])+packet[1:],5000) is None and receive(packet[:10],5000) is None
assert receive(encode(0xffffff,frame),0xffffff)==frame
for bad in (-1,0x1000000):
    try: encode(bad,frame)
    except ValueError: pass
    else: raise AssertionError("invalid VNI accepted")
assert max_inner_mtu(1500)==1450 and max_inner_mtu(1500,True)==1430
assert 1500 > max_inner_mtu(1500)
print(packet[:8].hex(" "))
print("PASS: header, VNI isolation, bounds, MTU")
```

本次輸出：

```text
08 00 00 00 00 13 88 00
PASS: header, VNI isolation, bounds, MTU
```

## 設計理由、替代方案、取捨與常見錯誤
使用 network-byte-order 並分離 VNI 驗證、frame 長度及 MTU 計算。接收器僅驗證教學模型要求，真實 RFC 接收行為另包含 reserved bits 處理，VNI=0 的部署用途也需查平台支持。替代可直接抓真實 UDP 封包用 Wireshark 觀察，這比 header 模型更能驗證外層路由。常見錯誤：忘記 inner Ethernet header、把 outer Ethernet header 再扣進 IP MTU、誤把 VTEP 當 workload endpoint、用 VNI 取代加密。

## 掌握程度檢查答案
1. 否。Underlay 依 outer destination IP（遠端 VTEP）路由，inner frame 封裝在 UDP payload。
2. 8950 bytes。
3. 先檢查 VTEP IP 互通與 outer UDP/4789 封包，再看 VNI、FDB/bridge domain；小 packet 通而大 packet 失敗則驗證 path MTU/ICMP/DF，不要只查 BGP。


## 實機參考：Linux namespaces
指定 Linux 6.x、iproute2 6.x、iputils、可選 tcpdump；本環境無 CAP_NET_ADMIN，Bash 語法檢查通過，以下網路操作**未驗證**。在隔離 VM 的新 Bash 檔案執行，root 權限只用於命名空間；若同名 namespace 已存在立即退出，不得刪除他人 namespace。

```bash
#!/usr/bin/env bash
set -euo pipefail
for n in vx18a vx18b; do
  if ip netns list | awk '{print $1}' | grep -Fxq "$n"; then
    echo "namespace exists: $n"; exit 1
  fi
done
ip netns add vx18a
trap 'ip netns del vx18b 2>/dev/null || :; ip netns del vx18a 2>/dev/null || :' EXIT
ip netns add vx18b
ip link add ul18a type veth peer name ul18b
ip link set ul18a netns vx18a
ip link set ul18b netns vx18b
for side in a b; do
  ns=vx18$side
  if [[ "$side" == a ]]; then oct=1; peer=2; else oct=2; peer=1; fi
  ip -n "$ns" link set lo up
  ip -n "$ns" link set ul18$side up
  ip -n "$ns" addr add 192.0.2.$oct/30 dev ul18$side
  ip -n "$ns" link add br0 type bridge
  ip -n "$ns" link set br0 mtu 1450 up
  ip -n "$ns" addr add 10.18.0.$oct/24 dev br0
  ip -n "$ns" link add vx0 type vxlan id 5000 local 192.0.2.$oct     remote 192.0.2.$peer dev ul18$side dstport 4789
  ip -n "$ns" link set vx0 mtu 1450 master br0 up
done
ip netns exec vx18a ping -c 3 -W 1 10.18.0.2
ip -n vx18a -d link show vx0
ip netns exec vx18a bridge fdb show dev vx0
# 可選抓封包（另一個 terminal 在命名空間仍存活時執行）：
# ip netns exec vx18a tcpdump -ni ul18a -vv udp port 4789
# VNI 錯配
ip -n vx18b link del vx0
ip -n vx18b link add vx0 type vxlan id 5001 local 192.0.2.2 remote 192.0.2.1 dev ul18b dstport 4789
ip -n vx18b link set vx0 mtu 1450 master br0 up
ip netns exec vx18a ping -c 2 -W 1 192.0.2.2
if ip netns exec vx18a ping -c 2 -W 1 10.18.0.2; then echo "VNI isolation failed"; exit 1; fi
ip -n vx18b link del vx0
ip -n vx18b link add vx0 type vxlan id 5000 local 192.0.2.2 remote 192.0.2.1 dev ul18b dstport 4789
ip -n vx18b link set vx0 mtu 1450 master br0 up
ip netns exec vx18a ping -c 3 -W 1 10.18.0.2
# EXIT trap 清除兩個 namespace
```

預期：正確 VNI ping 通、錯誤 VNI inner ping 失敗而 underlay ping 成功；bridge FDB 與 tcpdump 看到 remote VTEP、VNI 5000（與錯配時的 VNI）。若需手動 tcpdump，在第一次 ping 前暫停腳本或自行分段操作。
