# 32｜Ambient Mesh 資料平面：參考解答

**驗證狀態**：未驗證：本執行環境無 Kubernetes、Docker 或必要網路權限；以下為官方文件對照的實驗方案，實際結果須由學習者驗收。

## 參考解答與設計取捨

基線 `kubectl -n mesh-lab exec client-a -- curl -fsS --max-time 5 http://echo`。記錄 `kubectl -n mesh-lab get pods` 的 READY 欄位及容器數。確認沒有 sidecar；如要比較完整 Pod spec，可執行 `kubectl -n mesh-lab get pod client-a -o jsonpath="{.spec.containers[*].name}"`。執行 `kubectl label ns mesh-lab istio.io/dataplane-mode=ambient`，反覆檢查 `istioctl ztunnel-config workloads` 至 mesh-lab 為 HBONE，且 outsider 為 TCP（未加入）；再執行基線並比對 container 數。若 outsider 沒出現在該 ztunnel 的快取，另外查其 ns 未貼入網標籤；不能把缺席誤認為已有 protocol 證據。路徑：應用→重導→來源 ztunnel→HBONE→目的 ztunnel→應用；istiod 透過 xDS 下發，並非 HTTP request 中繼站。同節點仍按 ambient 資料平面處理。Label 沒反應應查 CNI logs 與支援版本，勿以注入 sidecar 補救。

## 掌握程度檢查答案

1. CNI 導流到節點代理。2. HTTP 授權、路由、L7 指標等；與目的端是否經 waypoint 有關。3. 控制平面與 CNI 更新非同步，需觀察代理狀態與流量。
