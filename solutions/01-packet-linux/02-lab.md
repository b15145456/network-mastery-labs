# IPv4、IPv6 與下一跳：由前綴找路徑：參考解答

~~~python
from ipaddress import ip_address,ip_network
routes=[('192.0.2.0/24','eth0',None),('198.51.100.0/24','eth0','192.0.2.1'),
('198.51.100.64/26','eth0','192.0.2.2'),('0.0.0.0/0','eth0','192.0.2.254'),
('2001:db8:1::/64','eth1',None),('2001:db8:2::/48','eth1','fe80::2')]
def lookup(dst,rs):
    d=ip_address(dst)
    candidates=[(ip_network(n),i,g) for n,i,g in rs if ip_network(n).version==d.version and d in ip_network(n)]
    if not candidates:return None
    n,i,g=max(candidates,key=lambda r:r[0].prefixlen)
    return n.prefixlen,i,g or dst,'ARP' if d.version==4 else 'ND'
tests={'192.0.2.5':(24,'eth0','192.0.2.5','ARP'),
'198.51.100.65':(26,'eth0','192.0.2.2','ARP'),
'198.51.100.180':(24,'eth0','192.0.2.1','ARP'),
'203.0.113.3':(0,'eth0','192.0.2.254','ARP'),
'2001:db8:1::a':(64,'eth1','2001:db8:1::a','ND'),
'2001:db8:2::5':(48,'eth1','fe80::2','ND'),'2001:db8:3::5':None}
for d,want in tests.items():
    assert lookup(d,routes)==lookup(d,routes[::-1])==want
    print(d,want)
~~~
以 prefix 長度而非列表順序決定。真實 FIB 常有更有效率的 trie；逐列掃描便於教學但不適合大量路由。本模型不模擬 ECMP、recursive lookup。常見錯誤：混用 IP versions，跨網段解析目的 MAC，link-local 不指定 interface。
掌握檢查：1. 不會，先 LPM。2. ND 只服務本地 link，遠端目的經 router。
驗證：Python 3.12.16 模型執行；未驗證實體路由設備。
