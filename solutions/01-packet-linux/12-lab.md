# Packet capture 與 RCA：證據導向定位故障：參考解答

實際抓包：在一次性 VM 終端 A 以 root 執行 tcpdump -i lo -nn -s 0 -w /tmp/f12-local.pcap 'tcp port 18812'（先確認 port 未使用）。終端 B 確認 ss -ltn 'sport = :18812' 無 listener，執行下列 Python；可將 port=18812 指定。終端 A Ctrl-C 結束後，用 tcpdump -nn -r /tmp/f12-local.pcap 與 tcpdump -nn -A -r /tmp/f12-local.pcap 讀取並刪除自己產生的 pcap。
~~~python
import socket,threading,http.server,http.client,errno
with socket.socket() as reserve:
    reserve.bind(('127.0.0.1',0)) # 抓包時替換 0 為 18812
    port=reserve.getsockname()[1]
with socket.socket() as probe:
    probe.settimeout(1)
    e=probe.connect_ex(('127.0.0.1',port))
    assert e==errno.ECONNREFUSED
    print('first: refused',port)
class Handler(http.server.BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(403);self.end_headers()
        self.wfile.write(b'local demo forbidden')
with http.server.HTTPServer(('127.0.0.1',port),Handler) as server:
    thread=threading.Thread(target=server.serve_forever,daemon=True)
    thread.start()
    try:
        c=http.client.HTTPConnection('127.0.0.1',port,timeout=1)
        try:
            c.request('GET','/')
            r=c.getresponse()
            assert r.status==403
            print('second:',r.status,r.read())
        finally:c.close()
    finally:server.shutdown();thread.join()
~~~
預期第一輪五元組 client ephemeral→127.0.0.1:18812 TCP SYN，reply RST/ACK，ss 無 listener；根因為無服務監聽，檢查 bind address/service。第二輪 handshake 與 HTTP 403，server access log 對應 request；根因是應用 policy，本例為刻意 handler，修正授權規則而不是 routing。替代方式：使用雙端 pcap 與 server metrics 更適合真實多 hop；本例 ephemeral port 自動選有短暫競爭，若被占用重跑。不可從單一 RST 斷言一定沒有 listener。
掌握檢查：1. 不能，還可能 route、其他 drop、回程問題；要雙端與規則證據。2. 不代表所有 flow/path 都正常，只證明此次應用可回應。
驗證：Python 3.12.16 實際 loopback TCP refusal/HTTP 403；無 tcpdump/CAP_NET_RAW，pcap 與 flags 實測未驗證。
