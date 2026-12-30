# Lab 27 — Gateway API 的 HTTP 路由

**目標：** 能以 Gateway API 在同一入口依 HTTP host/path 分派至兩個工作負載，並由資源 status 診斷路由未生效。先備：[Lab 22](../22-lab/README.md)、[Lab 23](../23-lab/README.md)。約 70 分鐘。

## 學習教材

Gateway API 將基礎設施與應用路由的責任分離：GatewayClass 定義 controller；Gateway 引用 class 與設定 listener（protocol、port、hostname、allowedRoutes）；HTTPRoute 由 parentRefs 附掛至 Gateway listener，定義 HTTP host、path 匹配及 backendRefs。backendRef.port 為 Service port 而非容器 port。Ingress 是另一個較早的 API，Gateway API 具有更明確的角色、status 與進階匹配；不是自動比所有 Ingress 實作性能更好。

假設已有支援 Gateway API 的 controller 及 Service payments（port 80）。例：
```yaml
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: public
spec:
  gatewayClassName: cilium
  listeners:
    - name: web
      protocol: HTTP
      port: 19090
      allowedRoutes:
        namespaces:
          from: Same
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: payments
spec:
  parentRefs:
    - name: public
      sectionName: web
  hostnames: ["pay.example.test"]
  rules:
    - matches:
        - path:
            type: PathPrefix
            value: /payments
      backendRefs:
        - name: payments
          port: 80
```

HTTP host header 必須符合 hostname；PathPrefix 以 path segment 為基礎，/payments 可匹配 /payments/123 但非 /paymentsx。若無相符 route，proxy 常回 404；若 backendRef 指錯或缺少權限，檢查 HTTPRoute status.parents.conditions（Accepted、ResolvedRefs）及 Gateway Programmed condition。status 不是 end-to-end connectivity 證明。跨 namespace route attachment 由 listener allowedRoutes 控制，跨 namespace backendRef 要由目標 namespace 的 ReferenceGrant 授權，兩者不同。

Cilium 使用 Envoy 作 L7 轉送。這個 kind lab 沒有雲 LB，使用 Gateway host network 模式使 Envoy 在 node 直接監聽高 port；生產情境可用 LB、外部防火牆與 TLS termination，避免直接暴露各 node。host network listener 必須避免 port 衝突。

## 環境追加

Lab 22 的 Cilium 1.20.6 文件要求 Gateway API v1.6.3 CRDs：
```bash
for crd in gatewayclasses gateways httproutes referencegrants grpcroutes backendtlspolicies tlsroutes; do
  kubectl apply --server-side -f "https://raw.githubusercontent.com/kubernetes-sigs/gateway-api/v1.6.3/config/crd/standard/gateway.networking.k8s.io_${crd}.yaml"
done
helm upgrade cilium cilium/cilium -n kube-system --version 1.20.6 --reuse-values \
  --set gatewayAPI.enabled=true --set gatewayAPI.hostNetwork.enabled=true
kubectl -n kube-system rollout status deployment/cilium-operator --timeout=300s
kubectl -n kube-system rollout status ds/cilium --timeout=300s
kubectl get gatewayclass
```
若未出現 cilium GatewayClass，可建立 controllerName 為 `io.cilium/gateway-controller`、name=cilium 的 GatewayClass（apiVersion gateway.networking.k8s.io/v1）。等 Accepted=True。

## 實作任務

`make_fixture lab27` 並把原 server 用 Service red:80 → 8080 暴露。新增另一個識別 backend：
```bash
kubectl -n lab27 run blue --image=python:3.12.12-alpine --labels=app=blue --command -- \
  python -u -c 'from http.server import BaseHTTPRequestHandler, HTTPServer
class H(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(b"blue\n")
HTTPServer(("0.0.0.0",8080), H).serve_forever()'
kubectl -n lab27 wait --for=condition=Ready pod/blue --timeout=180s
```

建立 blue Service（port 81 → 8080），Gateway `edge` 的 HTTP listener port 18080，以及 HTTPRoute：
- Host shop.example.test 與 /v1/red prefix 導至 red；
- 同 host 的 /v1/blue prefix 導至 blue；
- 其他 host/path 不匹配。

`docker inspect network-labs-worker` 取得 kind bridge IP；`docker run --rm --network kind nicolaka/netshoot:v0.14 curl -si --max-time 5 -H 'Host: HOST' http://NODE_IP:18080/PATH` 執行外部請求。

驗收：正確兩路應回不同 backend 的 body；錯 host/路徑不可得到 backend 的成功內容；Gateway status 與 HTTPRoute parent conditions 正常。將 blue backend port 人為改成 99，觀察路由 status 的 ResolvedRefs 或 error response，再修復。最後刪除此 namespace。

## 掌握程度檢查

1. Gateway Programmed=True，HTTPRoute Accepted=False，能說入口全正常嗎？
2. HTTPRoute hostname 設成 shop.example.test，但 curl node IP 不帶 Host header，為何可能 404？
3. 若 blue 位在另一 namespace，誰授權 cross-namespace backend reference？

參考：[Cilium Gateway API](https://docs.cilium.io/en/stable/network/servicemesh/gateway-api/gateway-api/)、[Gateway API HTTPRoute](https://gateway-api.sigs.k8s.io/api-types/httproute/)、[ReferenceGrant](https://gateway-api.sigs.k8s.io/api-types/referencegrant/)。

**驗證狀態：** Bash 語法及相關 YAML 已靜態檢查；Kubernetes/Cilium 實機行為未驗證。

[參考解答（完成後開啟）](../../solutions/03-kubernetes-cilium/27-lab.md)
