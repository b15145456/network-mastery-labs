# Lab 25 — Cilium L3/L4 與 L7 policy

**目標：** 能針對工作負載實作最小權限，並區分 transport 與 HTTP request 的限制。先備：[Lab 22](../22-lab/README.md)、[Lab 24](../24-lab/README.md)。約 70 分鐘。

## 學習教材

NetworkPolicy 以 Pod selector 決定受保護的 endpoint，規則描述允許的 ingress/egress。當 Pod 被 ingress policy 選中後，相應方向才進入預設拒絕模式；多個允許規則取聯集。Cilium 亦支援原生 NetworkPolicy，另提供 CiliumNetworkPolicy（CNP）以 endpoint identity、L7 proxy 等擴充。

L3/L4 以來源/目的 identity 或 IP、transport protocol、port 判定；不能區分同一 TCP port 上的 HTTP 路徑。L7 policy 讓支援的流量經 proxy（HTTP 由 Envoy），解析應用協定再允許/拒絕。因此增加成本與協定限制，對「未在 L7 proxy 解密的 TLS」無法直接看見 HTTP path。CNP 為 namespaced resource，以下獨立例只允許具 `role: metrics-reader` 的同 namespace endpoint 以 GET 存取 metrics 服務的 9090，且路徑限定：

```yaml
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata:
  name: metrics-read
spec:
  endpointSelector:
    matchLabels:
      app: telemetry
  ingress:
    - fromEndpoints:
        - matchLabels:
            role: metrics-reader
      toPorts:
        - ports:
            - port: "9090"
              protocol: TCP
          rules:
            http:
              - method: GET
                path: "^/metrics$"
```

省略 `rules` 時同一 port 任何 HTTP path 或其他 TCP payload 均可；路徑為 regex，勿把 /metrics.* 當唯一精確路徑。L7 HTTP deny 常得到 proxy 的 403，而 L3/L4 deny 往往是 connection failure/timeout。不能只靠兩者錯誤字串證明；還要比對規則及流量（Lab 26）。Ingress policy 不會無故隔離未設定的 egress；若加上 egress default deny，要另外考慮 DNS、外部依賴。

## 實作任務

`make_fixture lab25`，讓 server 公開普通 Service echo:80 → 8080。建立另一個 client：
```bash
kubectl -n lab25 run stranger --image=nicolaka/netshoot:v0.14 --labels=role=stranger --command -- sleep 86400
kubectl -n lab25 wait --for=condition=Ready pod/stranger --timeout=120s
```

建立只允許 role=probe 的 client 呼叫 app=echo 的 TCP 8080 的 CNP。先驗證 L3/L4；再修改成只允許 probe 發出 GET /status 請求（精確匹配），不得允許 /secret。最多一張 CNP，避免其他 allow policy 使規則放寬。非本任務的 Pod 不應受影響。

驗收矩陣（`curl -sS --max-time 3 -o /dev/null -w '%{http_code}\n' http://echo/PATH`）：

|client / 路徑|無 policy|只 L3/L4|加 L7|
|---|---|---|---|
|probe /status|200|200|200|
|probe /secret|200|200|拒絕|
|stranger /status|200|拒絕|拒絕|

另從 stranger 查 echo 的 DNS，說明 ingress-only 的限制。修復或刪除 CNP 後全部回復。清理 namespace。

## 掌握程度檢查

1. 若額外加一張 CNP 允許 probe 所有 TCP 8080，而未加 L7，是否可能使 /secret 又能讀？
2. 若服務改成 TLS，原本這張規則能直接依 HTTP 路徑判斷嗎？
3. ingress port 設 80 而不是 8080，為何可能無法達成需求？

參考：[Cilium L7 policy](https://docs.cilium.io/en/stable/security/policy/layer7/)、[Kubernetes NetworkPolicy](https://kubernetes.io/docs/concepts/services-networking/network-policies/)。

**驗證狀態：** Bash 語法及相關 YAML 已靜態檢查；Kubernetes/Cilium 實機行為未驗證。

[參考解答（完成後開啟）](../../solutions/03-kubernetes-cilium/25-lab.md)
