# Lab 27 參考解答

版本：Lab 22 基準，Gateway API 1.6.3。YAML 靜態語法檢查，未實機驗證 status、Envoy 或 HTTP 行為。
已執行 Bash 語法檢查及 YAML 解析（PyYAML 6.0.3），並以本機 Python 3.12.16（loopback、動態 port）驗證 blue HTTP fixture 回傳；不是 Gateway 實機驗證。

依教材先安裝 CRDs，升級 Helm 配置並建立 fixture、blue Pod。若沒有 Cilium GatewayClass：
```bash
kubectl apply -f - <<'YAML'
apiVersion: gateway.networking.k8s.io/v1
kind: GatewayClass
metadata:
  name: cilium
spec:
  controllerName: io.cilium/gateway-controller
YAML
```

```bash
kubectl -n lab27 expose pod server --name=red --port=80 --target-port=8080
kubectl -n lab27 expose pod blue --name=blue --port=81 --target-port=8080
kubectl -n lab27 apply -f - <<'YAML'
apiVersion: gateway.networking.k8s.io/v1
kind: Gateway
metadata:
  name: edge
spec:
  gatewayClassName: cilium
  listeners:
    - name: web
      protocol: HTTP
      port: 18080
      allowedRoutes:
        namespaces:
          from: Same
---
apiVersion: gateway.networking.k8s.io/v1
kind: HTTPRoute
metadata:
  name: shop
spec:
  parentRefs:
    - name: edge
      sectionName: web
  hostnames:
    - shop.example.test
  rules:
    - matches:
        - path:
            type: PathPrefix
            value: /v1/red
      backendRefs:
        - name: red
          port: 80
    - matches:
        - path:
            type: PathPrefix
            value: /v1/blue
      backendRefs:
        - name: blue
          port: 81
YAML
kubectl -n lab27 wait --for=condition=Programmed gateway/edge --timeout=120s
kubectl -n lab27 get httproute shop -o yaml
ADDR=$(docker inspect network-labs-worker --format '{{(index .NetworkSettings.Networks "kind").IPAddress}}')
fetch27() {
  docker run --rm --network kind nicolaka/netshoot:v0.14 curl -si --max-time 5 -H "Host: $1" "http://$ADDR:18080$2"
}
fetch27 shop.example.test /v1/red/items
fetch27 shop.example.test /v1/blue/items
fetch27 wrong.example.test /v1/red
fetch27 shop.example.test /v1/redx
kubectl -n lab27 patch httproute shop --type=json -p='[{"op":"replace","path":"/spec/rules/1/backendRefs/0/port","value":99}]'
kubectl -n lab27 get httproute shop -o yaml
fetch27 shop.example.test /v1/blue/items
kubectl -n lab27 patch httproute shop --type=json -p='[{"op":"replace","path":"/spec/rules/1/backendRefs/0/port","value":81}]'
fetch27 shop.example.test /v1/blue/items
kubectl delete namespace lab27
```

等待 Gateway 與 Route status 及 proxy 收斂再發送請求。預期 red body 含 server hostname、IP、path，blue body 為 blue；異常 route 可能非 2xx（通常 404 或 invalid backend 500），以 status/response 實測判斷。不應把「Service port 81」誤設成 backend target 8080。可以改成普通 LB Gateway（需要實際可達 LB 地址），與 hostNetwork 的 port conflict/入口暴露取捨不同。兩條 route rule 同置一 HTTPRoute 使管理容易，但不同應用團隊也可各自建立 HTTPRoute（共享 Gateway 時須管制 hostname 與 namespace）。

## 檢查答案
1. 否，Gateway 的基礎設施與 listener ready，但這條 route 沒有被接受。
2. HTTPRoute hostname 不匹配，無 route 選擇，因而可能 404。
3. backend Service 所在 namespace 的 ReferenceGrant；此外 parent route attachment 須滿足 Gateway allowedRoutes。
