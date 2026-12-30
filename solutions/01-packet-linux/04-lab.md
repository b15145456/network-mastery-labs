# UDP、DHCP、DNS：診斷端點啟動流程：參考解答

DORA 卡在 ACK 驗證，xid=45 不對，不能確認 client lease；查 client identity、server、xid、retry trace。
~~~python
import socket,struct
fmt='!HHHHHH'
def msg(i,f):return struct.pack(fmt,i,f,0,0,0,0)
with socket.socket(socket.AF_INET,socket.SOCK_DGRAM) as s, socket.socket(socket.AF_INET,socket.SOCK_DGRAM) as c:
    s.bind(('127.0.0.1',0));c.bind(('127.0.0.1',0))
    c.settimeout(.2);s.settimeout(.2)
    c.sendto(msg(0x4321,0),s.getsockname())
    data,addr=s.recvfrom(512)
    assert struct.unpack(fmt,data)[0]==0x4321
    s.sendto(msg(0x1234,0x8000),addr)
    s.sendto(msg(0x4321,0x8003),addr)
    for _ in range(2):
        data,peer=c.recvfrom(512)
        if peer!=s.getsockname() or len(data)!=12:continue
        i,f,*_=struct.unpack(fmt,data)
        if i!=0x4321 or not f&0x8000:
            print('ignore');continue
        assert f&15==3
        print('RCODE=3');break
    else:raise AssertionError('no matching response')
    c.sendto(msg(0x4321,0),s.getsockname())
    s.recvfrom(512)
    try:c.recvfrom(512)
    except TimeoutError:print('timeout')
    else:raise AssertionError('unexpected response')
~~~
真實 DNS 還要解析 question、nonce、來源、長度及安全性；本 header 無 question，不是 production resolver。實務用總 deadline 防持續錯包拖延。
掌握檢查：1. 不可，timeout 沒有 DNS response。2. 不可，TC=1 需重查完整答案（如 TCP）。
驗證：Python 3.12.16 實際 loopback UDP；DHCP 為固定 trace 推演。
