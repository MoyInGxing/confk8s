#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "========== Attestation Success Demo =========="
bash scripts/nodepool/apply.sh --reset-attestation
bash scripts/attestation/run.sh

echo
echo "========== Result =========="
cat logs/result.json
echo
kubectl get node thesis-lab-worker2 --show-labels

echo
echo "[OK] Attestation success demo finished"
