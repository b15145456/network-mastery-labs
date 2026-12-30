# Lab 26 — Hubble flow 故障判讀

**目標：** 能以來源/目的 identity、verdict、L7 response 及觀測點判讀連線失敗。先備：[Lab 24](../24-lab/README.md)、[Lab 25](../25-lab/README.md)。約 50 分鐘。

## 學習教材

Hubble 消費 Cilium datapath/agent/proxy 事件並整理成 flow metadata：source/destination IP、Pod、identity、direction、verdict、TCP flags；經 L7 proxy 的流量還有 HTTP 方法、路徑、status。單 node Hubble server 只看本地事件；Hubble Relay 聚合多 node，且 flow buffer 會回收舊紀錄。Hubble 不是完整 TCP stream capture，也不能保證每個 flow 都有 L7 payload；L7 觀測需要相關 proxy 或 visibility 配置，不能單由 TCP/80 推斷 HTTP status。

獨立例：worker A 的 client 請求 worker B 的 inventory。A 顯示 SYN FORWARDED 只代表觀測點允許，B 若顯示 ingress Policy denied DROPPED，才是更直接的 policy 證據。如果 B 出現 HTTP request DROPPED / DENIED 類事件，已進入 proxy；403 可能由 proxy 或應用回應，須配合 L7 request/reply 判斷。單純未看到 flow 不是「不存在」：可能 buffer 滿、filter 過窄、錯誤 node、未啟用觀測。

在本實驗使用 agent 內建 Hubble CLI，避免額外 Relay 安裝；先啟用 server：
```bash
helm upgrade cilium cilium/cilium -n kube-system --version 1.20.6 --reuse-values --set hubble.enabled=true
kubectl -n kube-system rollout status ds/cilium --timeout=300s
kubectl -n kube-system get pods -l k8s-app=cilium -o wide
```
在 server node agent（Lab 24 的 agent 查找法）執行：
```bash
kubectl -n kube-system exec AGENT -c cilium-agent -- hubble status
kubectl -n kube-system exec AGENT -c cilium-agent -- hubble observe --help
```
將 AGENT 換成實際 Pod 名。常用 `hubble observe --namespace lab26 --since 2m`、`--pod lab26/server`、`--verdict DROPPED`、`--protocol http`。如果事件不見，縮小到當下重發請求並收集兩端。

## 實作任務

使用 `make_fixture lab26` 並建立 echo:80 → 8080。使用 Lab 25 的語法建立 policy，使 probe 只允許 GET /ready；新增 role=other 的 client：
```bash
kubectl -n lab26 run other --image=nicolaka/netshoot:v0.14 --labels=role=other --command -- sleep 86400
kubectl -n lab26 wait --for=condition=Ready pod/other --timeout=120s
```

送出三種請求：probe /ready、probe /private、other /ready。為每種取得 curl observation 與 Hubble evidence，說明允許、L7 拒絕、L3/L4 拒絕分別在哪裡發生。

驗收：至少一筆可辨識的成功 L7 HTTP flow；一筆 HTTP denied/drop 或可由 HTTP policy 判定的 proxy failure；一筆由 transport policy denied 的 drop，需記錄來源、目的與 node。若缺事件，列出 filter、node、buffer 排除證據，不可用想像補齊。完成後刪除 namespace。

## 掌握程度檢查

1. client node 的 SYN 出現 FORWARDED，是否代表 end-to-end successful？
2. 使用 --protocol http 沒找到封包，但 TCP flow 存在。列出兩個合理原因。
3. 為何 Relay 能改善跨 node troubleshooting，卻不能補出早已被 buffer 覆蓋的歷史事件？

參考：[Hubble setup](https://docs.cilium.io/en/stable/observability/hubble/setup/)、[Hubble CLI](https://docs.cilium.io/en/stable/observability/hubble/hubble-cli/)、[L7 visibility](https://docs.cilium.io/en/stable/observability/visibility/)。

**驗證狀態：** Bash 語法及相關 YAML 已靜態檢查；Kubernetes/Cilium 實機行為未驗證。

[參考解答（完成後開啟）](../../solutions/03-kubernetes-cilium/26-lab.md)
