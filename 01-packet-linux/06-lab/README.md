# HTTP、TLS、QUIC：定位應用連線失敗的層次

## 目標
能以 client evidence 區別 TCP 可通、TLS 驗證失敗、HTTP 回應，及判斷 HTTP/3 的 transport 差異。先備 TCP/UDP；60 分鐘。

## 教材
HTTP 描述 request/response，狀態碼是應用結果。HTTPS 一般先建立 TCP，再 TLS handshake（SNI 告知欲訪問的 hostname，server 提供憑證，client 驗證 trust chain、期限、名稱），再 HTTP/1.1 或 HTTP/2；ALPN 協商應用協定。HTTP/3 以 QUIC transport over UDP，握手整合 TLS 1.3，stream multiplexing，某個 stream 丟包不必像 TCP byte stream 那樣阻塞其他 stream。HTTP/3 UDP 受阻時 client 可能回落 HTTP/2，成功 HTTP status 不等於 HTTP/3 成功。curl -V 顯示實際功能支援；--http3-only 只能在支援的 build 對 QUIC endpoint 測試。
例：憑證 SAN 僅 service.test，連該 host 得 HTTP 404，表示 TLS 已完成，應查資源；另一 host alias.test 連相同 IP，憑證名稱不符，在 HTTP 前就失敗。不要用 -k 當正式修復。
本地實驗：OpenSSL req -x509 -newkey rsa:2048 -nodes -days 1 -subj /CN=example.test -addext subjectAltName=DNS:example.test -keyout key.pem -out cert.pem 造臨時自簽憑證。openssl s_server -accept 127.0.0.1:PORT -cert cert.pem -key key.pem -www 提供 HTTPS 頁。curl --noproxy '*' --cacert cert.pem --resolve HOST:PORT:127.0.0.1 https://HOST:PORT/；--resolve 繞 DNS 但保留 hostname 檢查。不修改系統 trust store。

## 任務
在暫存目錄建立僅允許 demo.test 的 cert，在 loopback 啟動 HTTPS（選未占用 port）。對 demo.test、bad.test 使用相同 IP/port 及相同 CA，觀察 curl exit code/HTTP code 與 -v 證據。再移除 --cacert 觀察 trust failure。驗收：合法名稱 HTTP 200；錯名稱及不信任 cert 不取得 HTTP status 且 curl 失敗；比較原因。用 curl -V 判斷本機 QUIC/HTTP3 支援；說明若此 TLS server 沒支援 HTTP/3，即使 UDP port 可達也不能驗成 HTTP/3。結束關掉 server、刪除臨時私鑰。需 Python3（可選）、openssl、curl。

## 掌握檢查
1. TLS 成功而 HTTP 503，修 server cert 能解決嗎？
2. HTTP/2 請求成功能否證明 UDP 443 完整暢通？

官方：[RFC9110](https://www.rfc-editor.org/rfc/rfc9110)、[RFC8446](https://www.rfc-editor.org/rfc/rfc8446)、[RFC9114](https://www.rfc-editor.org/rfc/rfc9114)。
