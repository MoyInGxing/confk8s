#!/usr/bin/env bash
set -euo pipefail

NORMAL_NODE="${NORMAL_NODE:-thesis-lab-worker}"
CONF_NODE="${CONF_NODE:-thesis-lab-worker2}"

echo "[1/4] check nodes"
kubectl get node "$NORMAL_NODE" >/dev/null
kubectl get node "$CONF_NODE" >/dev/null

echo "[2/4] label normal node: $NORMAL_NODE"
kubectl label node "$NORMAL_NODE" thesis.nankai/node-role=normal --overwrite

echo "[3/4] label confidential node: $CONF_NODE"
kubectl label node "$CONF_NODE" thesis.nankai/node-role=confidential --overwrite
kubectl label node "$CONF_NODE" thesis.nankai/confidential=true --overwrite
kubectl label node "$CONF_NODE" thesis.nankai/attested=false --overwrite

echo "[4/4] taint confidential node"
kubectl taint node "$CONF_NODE" thesis.nankai/confidential=true:NoSchedule --overwrite || true

kubectl annotate node "$CONF_NODE" thesis.nankai/attestation-result=reset --overwrite
kubectl annotate node "$CONF_NODE" thesis.nankai/attestation-reason="initialized as unattested" --overwrite

echo "[OK] nodes initialized"
kubectl get nodes --show-labels
