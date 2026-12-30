# TCP/UDP socket programming：處理訊息邊界：參考解答

~~~python
import socket,struct
def frame(data):return struct.pack('!H',len(data))+data
def exact(sock,n):
    buf=bytearray()
    while len(buf)<n:
        part=sock.recv(min(2,n-len(buf)))
        if not part:raise EOFError('truncated')
        buf.extend(part)
    return bytes(buf)
def read(sock):
    n,=struct.unpack('!H',exact(sock,2))
    if n>32:raise ValueError('oversize')
    return exact(sock,n)
def run(payloads,want,error=None):
    with socket.socket() as listener,socket.socket() as c:
        listener.bind(('127.0.0.1',0));listener.listen()
        c.settimeout(1);c.connect(listener.getsockname())
        s,_=listener.accept()
        with s:
            s.settimeout(1)
            for p in payloads:c.sendall(p)
            c.shutdown(socket.SHUT_WR)
            for expected in want:assert read(s)==expected
            if error:
                try:read(s)
                except error:pass
                else:raise AssertionError('unexpected acceptance')
f=frame(b'abc')
run([f[:1],f[1:3],f[3:],frame(b'longer')+frame(b'')],[b'abc',b'longer',b''])
run([struct.pack('!H',33)],[],ValueError)
run([bytes([0,4])+b'xx'],[],EOFError)
with socket.socket(socket.AF_INET,socket.SOCK_DGRAM) as s,socket.socket(socket.AF_INET,socket.SOCK_DGRAM) as c:
    s.bind(('127.0.0.1',0));s.settimeout(.2)
    for data in [b'hello',b'',b'world']:c.sendto(data,s.getsockname())
    assert [s.recvfrom(32)[0] for _ in range(3)]==[b'hello',b'',b'world']
    c.sendto(b'12345',s.getsockname())
    assert s.recvfrom(2)[0]==b'12'
    try:s.recvfrom(32)
    except TimeoutError:pass
    else:raise AssertionError('unexpected remainder')
print('PASS')
~~~
本地連線測驗只保證小量傳輸；強制每次 recv≤2 可重現 partial read，不假定每次 send 的 packet split。設計亦可使用 buffered file wrapper、delimiter 或 application protocol library；此版 EOF 在 frame boundary 也回 EOFError，實務應另區分正常關閉。常見錯誤：一次 recv 當完整 frame、過大長度照收、把 UDP 零長當 EOF。
掌握檢查：1. 不是，正常 stream 還可有剩餘資料。2. 不能，UDP 允許零長 datagram。
驗證：Python 3.12.16 實際 localhost TCP/UDP，測試通過。
