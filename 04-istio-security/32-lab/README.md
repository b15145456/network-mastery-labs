# Lab 32｜Ambient Mesh 資料平面

**目標**：辨識未入網與入網 workload 的實際轉送路徑

**先備**：Lab 22、31。建議 45–90 分鐘；已能回答末尾問題且說明原因，可跳過。

## 學習教材

Istiod 負責控制平面（服務發現、組態下發、憑證）；Istio CNI 負責把 Pod 流量導入 ambient；ztunnel 為每節點 L4 代理，HBONE 在代理間承載 mTLS；waypoint 則提供目的端 L7 Envoy。Sidecar 將代理放在每個 Pod；ambient 共用節點代理，降低每 Pod 固定資源，但故障域與觀測位置不同。單純加標籤不代表資料平面已就緒。

### 共用實驗環境（Lab 32–39）
獨立 Linux + Docker + kind；使用 Kubernetes 1.35、Istio 1.32.2、Gateway API v1.6.1，kubectl 同 minor；不要使用 Cilium 課程的 cluster 或任何正式環境。Istio 1.30 已 EOL；版本可依官方支援表更新。先下載官方指定版本 istioctl，確認版本。
```bash
kind create cluster --name mesh-lab --image kindest/node:v1.35.0
test "$(kubectl config current-context)" = kind-mesh-lab || { echo "錯誤 context"; exit 1; }
kubectl apply --server-side -f https://github.com/kubernetes-sigs/gateway-api/releases/download/v1.6.1/standard-install.yaml
istioctl install --set profile=ambient --skip-confirmation
kubectl -n istio-system rollout status deployment/istiod --timeout=180s
kubectl -n istio-system rollout status daemonset/ztunnel --timeout=180s
kubectl create ns mesh-lab
kubectl create ns plain-lab
for sa in client-a client-b; do kubectl -n mesh-lab create sa "$sa"; done
for sa in client-a client-b; do
  kubectl -n mesh-lab run "$sa" --image=curlimages/curl:8.12.1 --restart=Never --overrides="{\"spec\":{\"serviceAccountName\":\"$sa\"}}" --command -- sleep 86400
done
kubectl -n plain-lab run outsider --image=curlimages/curl:8.12.1 --restart=Never --command -- sleep 86400
# 保留 image ENTRYPOINT，明確提供必要的 -text 參數。
kubectl apply -f - <<'YAML'
apiVersion: apps/v1
kind: Deployment
metadata:
  name: echo
  namespace: mesh-lab
spec:
  replicas: 1
  selector:
    matchLabels:
      app: echo
  template:
    metadata:
      labels:
        app: echo
    spec:
      containers:
      - name: http-echo
        image: hashicorp/http-echo:1.0.0
        args: ["-text=v1"]
        ports:
        - containerPort: 5678
YAML
kubectl -n mesh-lab expose deployment echo --port=80 --target-port=5678
kubectl -n mesh-lab rollout status deployment/echo --timeout=180s
kubectl -n mesh-lab wait --for=condition=Ready pod/client-a pod/client-b --timeout=180s
kubectl -n plain-lab wait --for=condition=Ready pod/outsider --timeout=180s
```
此為共用基礎設施，不是實作解答。每次延續 Lab 前再次核對目前 context=kind-mesh-lab，且 namespace/資源屬於此課程。若 image pull 失敗，先確認 registry 可達；勿使用正式帳密。獨立例：`kubectl label ns demo istio.io/dataplane-mode=ambient --overwrite` 將 demo namespace 加入；`istioctl ztunnel-config workloads` 觀察代理認知的 protocol/waypoint 欄位。HTTP 程式本身不需要 TLS 設定。整模組完成後 `kind delete cluster --name mesh-lab`。

## 實作任務與驗收

先記錄 mesh-lab 的 client-a 到 echo HTTP 是否成功。再將 mesh-lab 加入 ambient，plain-lab 保持未加入，等待資料平面收斂；比對 Pod container 數量和 ztunnel workload protocol，證明不是 sidecar 注入。繪製 client-a→echo 的資料路徑與控制路徑。驗收：curl 仍成功、mesh-lab workload 顯示 HBONE，outsider 非 HBONE。若不符，查 CNI/ztunnel/istiod Ready 與工作負載標籤。保留環境。

## 掌握程度檢查

1. 為何沒有 Envoy container 也可以 mTLS？
2. ztunnel 正常但 waypoint 故障，哪些能力可能失效？
3. 為何改 namespace label 後不能立即宣稱組態一致？

## 參考資料

[Ambient 安裝](https://istio.io/latest/docs/ambient/install/istioctl/) · [資料平面](https://istio.io/latest/docs/ambient/architecture/data-plane/) · [版本相容](https://istio.io/latest/docs/releases/supported-releases/) · [http-echo 參數](https://github.com/hashicorp/http-echo)

**驗證狀態**：未驗證：本執行環境無 Kubernetes、Docker 或必要網路權限；以下為官方文件對照的實驗方案，實際結果須由學習者驗收。

[參考解答（完成後開啟）](../../solutions/04-istio-security/32-lab.md)
