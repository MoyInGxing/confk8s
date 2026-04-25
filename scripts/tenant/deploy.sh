#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

TYPE="${1:-both}"

wait_pod_scheduled() {
  local ns="$1"
  local pod="$2"
  local timeout="${3:-90}"

  echo "[Wait] waiting for $ns/$pod to be scheduled"
  for i in $(seq 1 "$timeout"); do
    node="$(kubectl get pod "$pod" -n "$ns" -o jsonpath='{.spec.nodeName}' 2>/dev/null || true)"
    phase="$(kubectl get pod "$pod" -n "$ns" -o jsonpath='{.status.phase}' 2>/dev/null || true)"

    if [ -n "$node" ]; then
      echo "[OK] $ns/$pod scheduled to $node, phase=$phase"
      return 0
    fi

    sleep 1
  done

  echo "[WARN] $ns/$pod not scheduled after ${timeout}s"
  kubectl describe pod "$pod" -n "$ns" | tail -60 || true
  return 1
}

case "$TYPE" in
  normal)
    echo "[Deploy] normal tenant workload"
    kubectl apply -f workloads/tenant/normal-tenant-pod.yaml
    wait_pod_scheduled tenant-normal normal-tenant-pod 90 || true
    ;;

  confidential)
    echo "[Deploy] confidential tenant workload"
    kubectl apply -f workloads/tenant/confidential-tenant-pod.yaml
    wait_pod_scheduled tenant-confidential confidential-tenant-pod 90 || true
    ;;

  both)
    echo "[Deploy] normal + confidential tenant workloads"
    kubectl apply -f workloads/tenant/normal-tenant-pod.yaml
    kubectl apply -f workloads/tenant/confidential-tenant-pod.yaml
    wait_pod_scheduled tenant-normal normal-tenant-pod 90 || true
    wait_pod_scheduled tenant-confidential confidential-tenant-pod 90 || true
    ;;

  *)
    echo "Usage: bash scripts/tenant/deploy.sh {normal|confidential|both}"
    exit 1
    ;;
esac

echo
kubectl get pods -n tenant-normal -o wide
kubectl get pods -n tenant-confidential -o wide
