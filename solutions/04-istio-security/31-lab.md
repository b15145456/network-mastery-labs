# 31｜TLS 信任鏈與名稱驗證：參考解答

**驗證狀態**：已執行：OpenSSL 3.5.10，三組預期 exit code 分別為 0、2、2。

## 參考解答與設計取捨

在 `mktemp -d` 取得專用目錄後執行（不要在 repo 執行）：
```bash
openssl req -x509 -newkey rsa:2048 -noenc -keyout ca.key -out ca.crt -days 2 -subj /CN=LabRoot -addext basicConstraints=critical,CA:TRUE
openssl req -new -newkey rsa:2048 -noenc -keyout orders.key -out orders.csr -subj /CN=orders.example
printf 'basicConstraints=CA:FALSE
subjectAltName=DNS:orders.example
extendedKeyUsage=serverAuth
' > ext.cnf
openssl x509 -req -in orders.csr -CA ca.crt -CAkey ca.key -CAcreateserial -out orders.crt -days 1 -extfile ext.cnf
openssl verify -CAfile ca.crt -purpose sslserver -verify_hostname orders.example orders.crt
openssl verify -CAfile ca.crt -verify_hostname billing.example orders.crt
openssl verify -no-CAfile -no-CApath -no-CAstore orders.crt
```
第一組 OK，第二組 hostname mismatch，第三組找不到 issuer。常見錯誤是 CSR SAN 沒複製到簽署後憑證，或把私鑰當憑證發給客戶端。自建 CA 僅用於隔離 Lab；正式服務使用受管理的 PKI。

## 掌握程度檢查答案

1. IP 必須符合 IP SAN，而不是任意 DNS SAN。2. 不行，名稱識別獨立於 CA 信任。3. leaf 輪替可維持原信任根；root 通常要先部署重疊信任，再更新 leaf，避免部分客戶端失聯。
