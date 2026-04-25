#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "========== Attestation Failure Demo =========="
bash scripts/nodepool/apply.sh --reset-attestation

echo
echo "[Test] Generate tampered evidence"
bash scripts/attestation/run.sh --tamper-measurement || true

echo
echo "========== Result =========="
cat logs/result.json
echo
kubectl get node thesis-lab-worker2 --show-labels

echo
echo "[Expected] result=fail, attested=false"
echo "[OK] Attestation failure demo finished"
