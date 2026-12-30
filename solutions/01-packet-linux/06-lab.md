# HTTP、TLS、QUIC：定位應用連線失敗的層次：參考解答

以下 Python 3 產生臨時 cert，啟動 HTTPS listener，測量 client 行為；刻意用本地 server 不依賴第三方。
~~~python
import subprocess as sp,tempfile,socket,time,pathlib
with tempfile.TemporaryDirectory() as tmp:
    key=str(pathlib.Path(tmp)/'key.pem');cert=str(pathlib.Path(tmp)/'cert.pem')
    sp.run(['openssl','req','-x509','-newkey','rsa:2048','-nodes','-days','1',
        '-subj','/CN=demo.test','-addext','subjectAltName=DNS:demo.test',
        '-keyout',key,'-out',cert],check=True,capture_output=True)
    with socket.socket() as sock:
        sock.bind(('127.0.0.1',0));port=sock.getsockname()[1]
    server=sp.Popen(['openssl','s_server','-accept',f'127.0.0.1:{port}','-cert',cert,
        '-key',key,'-www'],stdout=sp.DEVNULL,stderr=sp.DEVNULL)
    try:
        for i in range(40):
            try:
                with socket.create_connection(('127.0.0.1',port),timeout=.1):break
            except OSError:time.sleep(.05)
        else:raise RuntimeError('server not ready')
        for host,trust,expected in [('demo.test',True,0),('bad.test',True,60),('demo.test',False,60)]:
            cmd=['curl','--noproxy','*','--max-time','5','-sS','-o','/dev/null','-w','%{http_code}',
                 '--resolve',f'{host}:{port}:127.0.0.1']
            if trust:cmd+=['--cacert',cert]
            r=sp.run(cmd+[f'https://{host}:{port}/'],capture_output=True,text=True)
            print(host,trust,r.returncode,r.stdout,r.stderr)
            assert r.returncode==expected and r.stdout==('200' if trust and expected==0 else '000')
    finally:
        server.terminate();server.wait(timeout=5)
~~~
curl 60 可能同時指多個 cert 驗證錯誤，依 stderr 判讀名稱 vs trust；HTTP code 000 是 curl 未取得 status 的表示，不是 HTTP status。curl -V 的 Features 若沒 HTTP3，不能聲稱測過 HTTP/3；即使有也要真實 QUIC server。選臨時 port 有小的 bind race；若碰到重跑。不要把 -k 視為修復。掌握檢查：1. 不一定，503 已是 HTTP 回應，先查服務狀態。2. 不行，HTTP/2 通常 TCP，與 UDP path 不等價。
驗證：Python 3.12.16、curl 8.14.1、OpenSSL 3.5.10 loopback；QUIC 只做概念/能力判斷，未驗證 HTTP/3 連線。
