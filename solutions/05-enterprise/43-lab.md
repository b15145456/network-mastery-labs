# 43｜VPN 與 Tunnel MTU：參考解答

**驗證狀態**：已執行：Python 3.12.16 位址與 MTU 模型 assertions；實際 tunnel 未驗證。

## 參考解答與設計取捨

A peer AllowedIPs=10.20.0.0/24，B peer=10.10.0.0/24（另視是否需 tunnel interface IP）；各自 route 遠端 CIDR 到 wg 介面，外層 endpoint 走原 underlay，必要時開轉送並允許雙方向流量。
```python
from ipaddress import ip_address, ip_network
a,b = map(ip_network,['10.10.0.0/24','10.20.0.0/24'])
mtu=1450-80
assert mtu==1370 and mtu-20-20==1330
assert not a.overlaps(b)
assert ip_address('10.30.0.1') not in a
```
MSS=1330 假定 IPv4/TCP 基本 header。先查 handshake 和 RX/TX，`ip route get` 檢查 remote 和 endpoint，觀察 ICMP PTB、DF 大小測試與雙邊 capture；勿先停用所有驗證。IPsec overhead 需按所用規格重新算。

## 掌握程度檢查答案

1. 缺路由、AllowedIPs mismatch、ACL 或對端轉送未開。2. IPv6 header 大小及 extension header 不同。3. MTU 約束所有內層 IP；MSS 只影響 TCP payload 並通常於握手協商。
