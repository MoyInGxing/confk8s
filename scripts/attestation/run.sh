#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

NODE="${NODE:-$CONF_NODE}"

if [ ! -f "$CONFk8S_ROOT/config/policy.json" ]; then
  echo "[init] policy.json not found, generating..."
  python3 "$CONFk8S_ROOT/attestation/make_policy.py" --node "$NODE"
fi

echo "[1/3] Generate simulated evidence"
python3 "$CONFk8S_ROOT/attestation/attestor.py" \
  --node "$NODE" \
  --out "$CONFk8S_ROOT/logs/evidence.json" \
  "$@"

echo "[2/3] Verify evidence and update node label"
python3 "$CONFk8S_ROOT/attestation/verifier.py" \
  --evidence "$CONFk8S_ROOT/logs/evidence.json" \
  --result "$CONFk8S_ROOT/logs/result.json"

echo "[3/3] Current confidential node status"
kubectl get node "$NODE" --show-labels
kubectl describe node "$NODE" | grep -A10 "Annotations" || true

echo "[OK] Attestation finished"
