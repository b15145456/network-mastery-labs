# Lab 22 — 從 Pod、Service 到叢集 DNS

**目標：** 能用實際 DNS 記錄、EndpointSlice 與 HTTP 回應辨識 Service 到 Pod 的轉送關係。先備：IPv4、TCP、DNS 基礎。約 60 分鐘（首次建立叢集另計）。

## 學習教材

Pod 有自己的網路 namespace 與 IP；同一個 Pod 的 containers 共用網路 namespace。Pod IP 是暫時的，應用不宜把它當成長久地址。Service 以 selector 找符合條件的 Pod，控制器透過 EndpointSlice 公布 backend IP、port 與 readiness。Service 的 ClusterIP 是虛擬地址；datapath 將對它的連線轉送到可用 endpoint，並處理回應方向的轉換。Lab 24 再觀察 Cilium 的實作。

CoreDNS 根據 Service 建立 DNS 記錄。例：`billing.shop.svc.cluster.local` 解析到 ClusterIP，並非逐個 Pod IP。叢集預設 search suffix 讓同 namespace 的 client 能用 `billing`。跨 namespace 使用 `billing.shop` 或 FQDN。Headless Service（`clusterIP: None`）不分配 VIP，DNS 回傳可用的 endpoint IP，選擇 backend 的責任留給 client；適合特定 peer discovery，但須妥善處理快取及故障切換。

宣告例（不需執行）：假設存在標籤 `app: billing` 的 Pod，且 listening port 是 9090：

```yaml
apiVersion: v1
kind: Service
metadata:
  name: billing
spec:
  selector:
    app: billing
  ports:
    - port: 80
      targetPort: 9090
```

`port` 是 Service port，`targetPort` 是 Pod listening port；`containerPort` 只是描述資訊，不會自行開 socket。即使 selector 選不到可用 backend，ClusterIP 與 DNS 記錄仍可能存在。因此 DNS success 不等於應用可達。直接打 Pod IP 可隔離 Service 選擇問題，但仍會受 Pod 路由與 policy 影響。

## 共用實驗環境（Lab 22–30）

建議專用 Linux VM，至少 4 vCPU、8 GB RAM、kernel 6.6 並支援 eBPF、WireGuard、iptables TPROXY；Docker Engine 28、kind v0.30.0、kubectl v1.34.0、Helm v3.19、Python 3（用於後續 JSON 檢閱）、Cilium chart 1.20.6。需可從公開 registry 下載映像。這裡使用 kind Kubernetes 1.34.0（固定 image digest），採 Cilium kube-proxy replacement 以維持後續 Lab 一致。**此配置未在課程製作環境實機驗證**。不要套用到既有叢集。首次建立時執行：

```bash
cat > /tmp/network-labs-kind.yaml <<'YAML'
kind: Cluster
apiVersion: kind.x-k8s.io/v1alpha4
networking:
  disableDefaultCNI: true
  kubeProxyMode: none
nodes:
  - role: control-plane
  - role: worker
  - role: worker
YAML
kind create cluster --name network-labs --config /tmp/network-labs-kind.yaml \
  --image kindest/node:v1.34.0@sha256:7416a61b42b1662ca6ca89f02028ac133a309a2a30ba309614e8ec94d976dc5a
# 每次重新開 shell，先確認 context
kubectl config use-context kind-network-labs
kubectl config current-context
API_IP=$(docker inspect network-labs-control-plane --format '{{(index .NetworkSettings.Networks "kind").IPAddress}}')
helm repo add cilium https://helm.cilium.io/
helm repo update
helm install cilium cilium/cilium -n kube-system --version 1.20.6 \
  --set kubeProxyReplacement=true --set k8sServiceHost="$API_IP" --set k8sServicePort=6443
kubectl -n kube-system rollout status ds/cilium --timeout=300s
kubectl wait --for=condition=Ready nodes --all --timeout=300s
kubectl -n kube-system rollout status deployment/coredns --timeout=300s
kubectl get nodes
```

若未成功，先依 [Cilium system requirements](https://docs.cilium.io/en/stable/operations/system_requirements/) 確認核心能力，再讀 `kubectl -n kube-system get pods` 與 `kubectl -n kube-system logs ds/cilium`。節點 NotReady 直到 CNI ready 是正常的暫態，不要繼續覆蓋 CNI。全部 Lab 結束後可 `kind delete cluster --name network-labs`。

### 共用應用 fixture

以下 Bash function 只建立隔離 namespace、跨節點的 HTTP Pod 和診斷 client，不建立 Service。每個 Lab 使用獨立名稱；後續出現 `make_fixture` 都需先在當下 shell 定義此函式（可另存自己的 shell script）。server 回應 hostname、來源 IP 和路徑，避免只憑 HTTP status 猜測。Client 使用 netshoot v0.14，server 使用 Python 3.12.12 Alpine。兩個映像固定版本 tag，非 digest；registry tag 未經本環境實際拉取確認。

```bash
make_fixture() {
  [ "$(kubectl config current-context)" = kind-network-labs ] || return 1
  local ns="$1"
  kubectl create namespace "$ns" || return 1
  kubectl -n "$ns" run server --image=python:3.12.12-alpine --labels=app=echo \
    --overrides='{"spec":{"nodeName":"network-labs-worker2"}}' --command -- \
    python -u -c 'from http.server import BaseHTTPRequestHandler, HTTPServer
import socket
class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.end_headers()
        self.wfile.write(f"{socket.gethostname()} {self.client_address[0]} {self.path}\n".encode())
HTTPServer(("0.0.0.0", 8080), Handler).serve_forever()'
  kubectl -n "$ns" run probe --image=nicolaka/netshoot:v0.14 --labels=role=probe \
    --overrides='{"spec":{"nodeName":"network-labs-worker"}}' --command -- sleep 86400
  kubectl -n "$ns" wait --for=condition=Ready pod --all --timeout=180s
}
make_fixture lab22
```

觀測工具：`kubectl -n lab22 get pod -o wide` 看 IP、node；`kubectl exec -n lab22 probe -- dig +short NAME` 查 DNS；`kubectl exec -n lab22 probe -- curl -sS --max-time 3 http://ADDRESS:PORT/path` 發送 bounded request；`kubectl -n lab22 get endpointslices -l kubernetes.io/service-name=NAME -o yaml` 檢閱 endpoints。建議每次改資源後等待 EndpointSlice 與 DNS cache 收斂，不要立即宣告失敗。

## 實作任務

在 lab22 讓 probe 呼叫名為 `catalog` 的普通 Service，公開 port 81、backend 為 server 的 8080。再建立一個名為 `catalog-peers` 的 headless Service，供具備 backend 選擇能力的 client 使用。

驗收：
1. 從 probe 分別查兩個完整 DNS 名稱，記錄普通 Service VIP 與 headless 回傳 IP 的來源；普通 Service 的 81 和 server 的 8080 都能得到 server 回應。
2. EndpointSlice 中的 port、endpoint IP 與上述證據一致。
3. 暫時把普通 Service selector 改成不存在的 label，證明 DNS 仍有記錄但 EndpointSlice 無 backend；HTTP 失敗。headless 與直接 Pod IP 仍成功。最後修復。
4. 為每次失敗標出具體出問題的層；清理 `kubectl delete namespace lab22`。

## 掌握程度檢查

1. 只有 Service port 改成 82，Pod 不重啟；DNS 記錄是否應改？哪個 port 能用？
2. 普通 Service 的 FQDN 可解析但 curl timeout，你會追加哪些觀測去區分是 backend 選擇或 Pod 網路故障？
3. Headless DNS 回傳多個 IP，會由 Kubernetes 保證每次 HTTP request 平均負載嗎？為什麼？

參考：[Services](https://kubernetes.io/docs/concepts/services-networking/service/)、[DNS](https://kubernetes.io/docs/concepts/services-networking/dns-pod-service/)、[EndpointSlice](https://kubernetes.io/docs/concepts/services-networking/endpoint-slices/)、[kind release](https://github.com/kubernetes-sigs/kind/releases/tag/v0.30.0)、[kind config](https://kind.sigs.k8s.io/docs/user/configuration/)、[Cilium Kubernetes 相容性](https://docs.cilium.io/en/stable/network/kubernetes/requirements/)、[Cilium kind](https://docs.cilium.io/en/stable/installation/kind/)。

**驗證狀態：** Bash 語法及相關 YAML 已靜態檢查；Kubernetes/Cilium 實機行為未驗證。

[參考解答（完成後開啟）](../../solutions/03-kubernetes-cilium/22-lab.md)
