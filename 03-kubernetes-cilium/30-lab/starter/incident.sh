#!/usr/bin/env bash
# Fault fixture; run it but don't read it until after this lab.
set -euo pipefail
[[ "$(kubectl config current-context)" == kind-network-labs ]]
mode="${1:-}"
case "$mode" in A|B|C|reset) ;; *) echo 'usage: bash incident.sh A|B|C|reset'; exit 2;; esac
ns=lab30
kubectl -n "$ns" get pod server >/dev/null
kubectl -n "$ns" get svc echo >/dev/null
kubectl -n "$ns" delete cnp incident --ignore-not-found >/dev/null
kubectl -n "$ns" delete pod probe --ignore-not-found >/dev/null
kubectl -n "$ns" apply -f - <<YAML
apiVersion: v1
kind: Pod
metadata:
  name: probe
  labels:
    role: probe
spec:
  nodeName: network-labs-worker
  dnsPolicy: $([[ "$mode" == B ]] && echo None || echo ClusterFirst)
  $([[ "$mode" == B ]] && echo 'dnsConfig: {nameservers: ["192.0.2.53"]}' || echo '# default DNS')
  containers:
    - name: probe
      image: nicolaka/netshoot:v0.14
      command: ["sleep", "86400"]
      securityContext:
        capabilities:
          add: ["NET_ADMIN"]
YAML
kubectl -n "$ns" wait --for=condition=Ready pod/probe --timeout=180s >/dev/null
case "$mode" in
  A)
    kubectl -n "$ns" apply -f - >/dev/null <<'YAML'
apiVersion: cilium.io/v2
kind: CiliumNetworkPolicy
metadata:
  name: incident
spec:
  endpointSelector:
    matchLabels:
      app: echo
  ingress:
    - fromEndpoints:
        - matchLabels:
            role: trusted
      toPorts:
        - ports:
            - port: "8080"
              protocol: TCP
YAML
    ;;
  C)
    target=$(kubectl -n "$ns" get pod server -o jsonpath='{.status.podIP}')
    kubectl -n "$ns" exec probe -- ip route add blackhole "$target/32"
    ;;
esac
echo "Scenario $mode prepared. Allow reconciliation, then measure."
