# TCP/UDP socket programming：處理訊息邊界

## 目標
能正確處理 TCP byte stream 的訊息 framing，並區別 UDP datagram 讀取語意。先備 [Lab 03](../03-lab/README.md)、[Lab 04](../04-lab/README.md)；60 分鐘。

## 教材
TCP send/recv 與應用訊息不是一對一；接收可能半包或多包合併。需依協定解析邊界（固定長、delimiter 或 length prefix）。Length-prefix 可用 struct.pack('!H',len(data)) 表兩 byte big-endian。socket.recv(n) *最多* n bytes，回空 bytes 表 EOF；應循環直到取得需要大小，EOF 中斷 frame 要視為協定錯誤。sendall 保證傳到本機 socket（不是對端應用已處理），timeout 避免永久等；長度先限制以避免資源耗盡。UDP recvfrom(n) 一次讀一個 datagram，太小 buffer 會截斷而非留給下次 recv；零長 datagram 合法，不等同 TCP EOF。
例：newline 協定收到 b'AB'、b'C\nDE'、b'F\n'，解析出 ABC、DEF；若只假設每次 recv 一個訊息會誤判。length-prefix 相較 delimiter 不必 escape 內容，但是需處理惡意過大長度與 EOF。
Python 可用 socket.socketpair() 做真實本機 stream 測試（Unix socket，而非 TCP）；本任務改用 localhost TCP，listen/accept/connect、bind port 0、settimeout。測試同一連線中多 frame，失敗情境使用另一條連線。

## 任務
造 TCP length-prefix reader：2 byte unsigned 長度，最多 32 payload bytes、允許空 frame。用本機 TCP 測 3 種合法情況：分多段送 b'abc' 的 header/payload；一次 send 接續 b'longer' 與空訊息 frame；讀出三個正確 payload。測長度=33 應立即拒絕、header 說 4 但送 2 bytes 後 shutdown write 應拒絕 truncated。不能靠 sleep 切割；可令 reader 每次 recv 量小以測 partial。
另做 UDP localhost：送 b'hello'、b''、b'world'，recvfrom(32) 應讀三個 datagram；再送 5 bytes 用 recvfrom(2)，下一個 recv 不可讀到剩餘 3 bytes（用 timeout 驗證）。驗收六項皆符合，ports 由 OS 選，連線/socket 都關閉。

## 掌握檢查
1. TCP client sendall(100 bytes)，server recv(100) 回 60 bytes，剩下 40 bytes 必然丟了嗎？
2. UDP recvfrom 回 b''，可當 EOF 關閉嗎？

官方：[Python Socket HOWTO](https://docs.python.org/3/howto/sockets.html)、[socket library](https://docs.python.org/3/library/socket.html)。
