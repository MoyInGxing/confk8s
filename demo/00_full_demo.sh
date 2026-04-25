#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo
echo "========== [0] Clean old workloads =========="
bash scripts/workload/cleanup.sh

echo
echo "========== [1] Apply node pools =========="
bash scripts/nodepool/apply.sh --reset-attestation
bash scripts/nodepool/status.sh
bash scripts/nodepool/validate.sh

echo
echo "========== [2] Deploy normal workload =========="
bash scripts/workload/deploy.sh normal

echo
echo "========== [3] Deploy confidential workload before attestation =========="
bash scripts/workload/deploy.sh confidential
echo
echo "[Expected] confidential-pod should be Pending because attested=false"
kubectl describe pod confidential-pod | tail -25 || true

echo
echo "========== [4] Run simulated remote attestation =========="
bash scripts/attestation/run.sh

echo
echo "========== [5] Recreate confidential workload after attestation =========="
kubectl delete pod confidential-pod --ignore-not-found=true
bash scripts/workload/deploy.sh confidential

echo
echo "========== [6] Final status =========="
bash scripts/system/status.sh

echo
echo "[OK] Full demo finished"
