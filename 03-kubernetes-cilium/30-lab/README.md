# Lab 30 — Kubernetes 網路故障定位

**目標：** 能用最少但足夠的分層觀測，區分 DNS、Pod 路由與 Cilium policy 故障，提出可驗證 RCA。先備：[Lab 22](../22-lab/README.md)、[Lab 24](../24-lab/README.md)、[Lab 25](../25-lab/README.md)、[Lab 26](../26-lab/README.md)。約 75 分鐘。

## 學習教材

將故障沿依賴鏈拆成：
1. client DNS 是否取得正確 Service VIP（查 resolver、FQDN 與返回碼）？
2. Service/EndpointSlice 是否能連結至正確 Pod IP/port（觀察資源狀態）？
3. client 到目的 IP 的 route 是否存在、使用正確介面？Pod 內用 `ip route get ADDRESS`，必要時檢查 `ip route`。注意 socket-LB 可能使 VIP 的實際連線轉到 backend IP，故要另外查 backend IP。
4. policy 是否允許特定方向？用 Hubble verdict、CNP 選擇範圍來證明。
5. server 是否正在 listen，是否接受特定來源與 request？應用回應或從 server namespace 的 local request 可輔助。

獨立例：某 Pod 的 orders DNS 成功，VIP connection 被拒，直接向其 EndpointSlice 所記錄的 Pod port 連線成功。這支持 Service frontend → backend mapping 的問題假設；再檢查 Service targetPort 與 BPF maps，發現 mapping 錯誤。將 targetPort 修正後重做原測試，且不改 policy/JVM。注意這不是唯一可能（也可能有 Service path 特有故障），所以必須驗證中間狀態。對一個症狀反覆換元件沒有排除法的證據價值，並可能掩蓋根因。

## 實作任務

建立共用 fixture 並確認基線：
```bash
make_fixture lab30
kubectl -n lab30 expose pod server --name=echo --port=80 --target-port=8080
kubectl -n lab30 exec probe -- curl -sS --max-time 3 http://echo.lab30.svc.cluster.local/test
```
確保 Hubble 已依 Lab 26 啟用，並關閉 Lab 29 的 encryption。從本 Lab 資料夾執行 `bash starter/incident.sh A`（另測 B、C；不要先讀 script，它只用於準備故障）。此 script 僅操作 lab30 namespace，允許 probe 容器在自己的 network namespace 使用 NET_ADMIN 來準備路由故障；不應在其他叢集執行。

對每個 scenario，使用相同 workflow 診斷，等控制器收斂。最初症狀皆為上述 curl 沒成功。你需要記錄：

| 觀測 | 證據／數值 |
|---|---|
| DNS FQDN 的結果、resolver | |
| 直接 Service IP:80、Pod IP:8080 的 bounded request | |
| EndpointSlice readiness/port | |
| client route lookup | |
| Hubble verdict（需要時） | |
| 根因、影響範圍、最小修復 | |
| 修復後原 request | |

驗收：A/B/C 各有獨立根因及最小修復，至少兩個可交叉佐證的觀測，不能只把所有 network policy 清掉或重建 cluster 謂之修復。DNS 故障時以 `cat /etc/resolv.conf`、對指定 CoreDNS Service IP 查詢考慮 resolver 問題；CNI 路由使用 Pod namespace 檢查，不以 node route 直接取代；policy 需引用實際匹配的 rule/source identity。因 Pod 的 dnsPolicy 不可 live 更新，修復此案例可能需要重建 client Pod。

各 case 完成後 `bash starter/incident.sh reset` 可恢復基線（reset 不應當作最小修復）。最終刪除 `kubectl delete namespace lab30`。

## 掌握程度檢查

1. DNS timeout，但直接連 ClusterIP 及 Pod IP 都成功，下一步如何區分 resolver config 與 DNS server down？
2. DNS 成功、直接 Pod IP 失敗、EndpointSlice ready，為何還不能只憑這些確定 policy？
3. 修復完成後僅見 Hubble FORWARDED，為何還要重跑原始 client request？

參考：[Debug Services](https://kubernetes.io/docs/tasks/debug/debug-application/debug-service/)、[DNS troubleshooting](https://kubernetes.io/docs/tasks/administer-cluster/dns-debugging-resolution/)、[Hubble CLI](https://docs.cilium.io/en/stable/observability/hubble/hubble-cli/)。

**驗證狀態：** Bash 語法及相關 YAML 已靜態檢查；Kubernetes/Cilium 實機行為未驗證。

[參考解答（完成後開啟）](../../solutions/03-kubernetes-cilium/30-lab.md)
