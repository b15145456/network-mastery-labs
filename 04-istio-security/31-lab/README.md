# Lab 31｜TLS 信任鏈與名稱驗證

**目標**：建立可驗證的服務憑證並區分信任鏈與主機名稱失效

**先備**：Lab 06。建議 45–90 分鐘；已能回答末尾問題且說明原因，可跳過。

## 學習教材

TLS 用伺服器證書公開金鑰證明對端持有私鑰，信任根則建立身分信任。CA 自簽並非不安全，前提是客戶端透過可信管道事先持有 CA。SAN（subjectAltName）界定可驗證的 DNS 名稱；CN 不應視為 SAN 的替代。憑證有效期、金鑰用途、CA 路徑與名稱必須各自滿足。TLS 加密不等於應用程式授權。

獨立例：若憑證已受信任且 SAN 是 backup.example，客戶端以 storage.example 驗證時仍會失敗。用 OpenSSL：
- `openssl req -x509 -newkey rsa:2048 -noenc -keyout ca.key -out ca.crt -days 2 -subj /CN=PracticeCA -addext basicConstraints=critical,CA:TRUE` 產生練習 CA。
- `openssl req -new -newkey rsa:2048 -noenc -keyout leaf.key -out leaf.csr -subj /CN=backup.example` 產生 CSR。
- `openssl x509 -req -in leaf.csr -CA ca.crt -CAkey ca.key -CAcreateserial -out leaf.crt -days 1 -extfile extension.cnf` 由 CA 簽署。extension.cnf 以普通文字逐行指定 `basicConstraints=CA:FALSE`、`subjectAltName=DNS:backup.example`、`extendedKeyUsage=serverAuth`。
- `openssl verify -CAfile ca.crt -verify_hostname backup.example leaf.crt` 同時檢查路徑及名稱；`openssl x509 -in leaf.crt -noout -text` 查實際內容。

工程取捨：短效憑證降低外洩有效期但需可靠自動輪替。私鑰只存在本機暫存目錄，不應提交。

## 實作任務與驗收

在空白暫存目錄建立內部 CA 與一張只用於 `orders.example` 的伺服器憑證。提交指令紀錄以及三組驗證輸出：正確名稱及 CA 成功；使用 `billing.example` 失敗；不信任該 CA 失敗。檢查 leaf 不是 CA，且包含 serverAuth。不要關閉驗證或匯入系統信任庫。清除所有金鑰。

## 掌握程度檢查

1. 憑證未過期且 CA 正確，為何 IP 連線仍可能失敗？
2. 憑證被另一個受信任 CA 簽署，但 SAN 不符，是否安全接受？
3. 輪替 leaf 和輪替 root 的部署風險有何差異？

## 參考資料

[OpenSSL verify](https://docs.openssl.org/3.5/man1/openssl-verify/) · [RFC 9525](https://www.rfc-editor.org/rfc/rfc9525.html)

**驗證狀態**：已執行：OpenSSL 3.5.10，三組預期 exit code 分別為 0、2、2。

[參考解答（完成後開啟）](../../solutions/04-istio-security/31-lab.md)
