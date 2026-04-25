#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NODE="${NODE:-thesis-lab-worker2}"

echo "[1/3] generate evidence"
python3 "$ROOT/attestation/attestor.py" \
  --node "$NODE" \
  --out "$ROOT/logs/evidence.json" \
  "$@"

echo "[2/3] verify evidence and update node label"
python3 "$ROOT/attestation/verifier.py" \
  --evidence "$ROOT/logs/evidence.json" \
  --result "$ROOT/logs/result.json"

echo "[3/3] current node status"
kubectl get node "$NODE" --show-labels
kubectl describe node "$NODE" | grep -A8 "Annotations" || true

echo "[OK] attestation finished"
