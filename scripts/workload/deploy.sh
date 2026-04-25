#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

TYPE="${1:-}"

check_scheduler() {
  echo "[Check] kube-system control-plane components"
  kubectl get pods -n kube-system -o wide | egrep 'scheduler|apiserver|controller' || true
}

wait_pod_scheduled() {
  local pod="$1"
  local timeout="${2:-90}"

  echo "[Wait] waiting for $pod to be scheduled, timeout=${timeout}s"
  for i in $(seq 1 "$timeout"); do
    node="$(kubectl get pod "$pod" -o jsonpath='{.spec.nodeName}' 2>/dev/null || true)"
    phase="$(kubectl get pod "$pod" -o jsonpath='{.status.phase}' 2>/dev/null || true)"

    if [ -n "$node" ]; then
      echo "[OK] $pod scheduled to $node, phase=$phase"
      return 0
    fi

    sleep 1
  done

  echo "[WARN] $pod not scheduled after ${timeout}s"
  kubectl describe pod "$pod" | tail -60 || true
  return 1
}

case "$TYPE" in
  normal)
    echo "[Deploy] normal workload"
    check_scheduler
    kubectl apply -f workloads/normal-pod.yaml
    wait_pod_scheduled normal-pod 90 || true
    kubectl get pod normal-pod -o wide
    ;;

  confidential)
    echo "[Deploy] confidential workload"
    check_scheduler
    kubectl apply -f workloads/confidential-pod.yaml
    wait_pod_scheduled confidential-pod 90 || true
    kubectl get pod confidential-pod -o wide
    ;;

  both)
    echo "[Deploy] normal + confidential workloads"
    check_scheduler
    kubectl apply -f workloads/normal-pod.yaml
    kubectl apply -f workloads/confidential-pod.yaml
    wait_pod_scheduled normal-pod 90 || true
    wait_pod_scheduled confidential-pod 90 || true
    kubectl get pods -o wide
    ;;

  *)
    echo "Usage: bash scripts/workload/deploy.sh {normal|confidential|both}"
    exit 1
    ;;
esac
