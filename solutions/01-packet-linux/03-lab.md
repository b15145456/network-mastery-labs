# TCP：由序號與 ACK 診斷重傳：參考解答

ACK=201、401，缺 201–300；301–400 先緩存，缺口補上後累積確認。rwnd=0 無法再收普通新 payload，可能 persist 探測。重複 seq/len 需排除重複抓包，雙端與時間證據有助辨別。
~~~python
import socket,subprocess
with socket.socket() as listener,socket.socket() as client:
    listener.bind(('127.0.0.1',0)); listener.listen()
    port=listener.getsockname()[1]
    client.connect(listener.getsockname())
    conn,_=listener.accept()
    cmd=['ss','-tin','state','established',f'( sport = :{port} or dport = :{port} )']
    with conn:
        out=subprocess.check_output(cmd,text=True)
        print(out)
        assert str(port) in out
assert str(port) not in subprocess.check_output(cmd,text=True)
~~~
不要把 TIME-WAIT 當 ESTAB；ss 欄位依 kernel/iproute2 而異，pcap 也不保證對端收到。
掌握檢查：1. 991（假設 991 是下一期待 byte）。2. 不行，受 cwnd 限制。
驗證：Python 3.12.16、iproute2 6.15.0 實際 loopback，ss 在本環境報 netlink 權限警告，但 ESTAB 列表與 assertion 通過；重傳為 trace 推演。
