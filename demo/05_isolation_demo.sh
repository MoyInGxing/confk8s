#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "========== Isolation Demo =========="
bash scripts/workload/cleanup.sh
bash scripts/nodepool/apply.sh --reset-attestation

echo
echo "[1] Deploy confidential workload while attested=false"
bash scripts/workload/deploy.sh confidential

echo
echo "[2] Check scheduling result"
kubectl get pods -o wide
echo
kubectl describe pod confidential-pod | tail -30 || true

echo
echo "[Expected] confidential-pod should stay Pending"
echo "[OK] Isolation demo finished"
