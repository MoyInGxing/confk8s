#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

echo "========== Nodes =========="
kubectl get nodes -o wide

echo
echo "========== NodePool Status =========="
python3 "$CONFk8S_ROOT/scripts/nodepool/manager.py" status

echo
echo "========== Workloads =========="
kubectl get pods -o wide || true

echo
echo "========== Confidential Node Taints =========="
kubectl describe node "$CONF_NODE" | grep -A8 "Taints" || true

echo
echo "========== Attestation Result =========="
if [ -f "$CONFk8S_ROOT/logs/result.json" ]; then
  cat "$CONFk8S_ROOT/logs/result.json"
else
  echo "No attestation result yet."
fi

echo
echo "========== Evidence =========="
if [ -f "$CONFk8S_ROOT/logs/evidence.json" ]; then
  cat "$CONFk8S_ROOT/logs/evidence.json"
else
  echo "No evidence yet."
fi
