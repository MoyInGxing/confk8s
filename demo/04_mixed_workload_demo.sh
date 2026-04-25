#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "========== Mixed Workload Demo =========="
bash scripts/workload/cleanup.sh
bash scripts/nodepool/apply.sh --reset-attestation

echo
echo "[1] Run attestation first"
bash scripts/attestation/run.sh

echo
echo "[2] Deploy normal + confidential workloads"
bash scripts/workload/deploy.sh both

echo
echo "========== Mixed Deployment Result =========="
kubectl get pods -o wide

echo
echo "[Expected]"
echo "normal-pod       -> thesis-lab-worker"
echo "confidential-pod -> thesis-lab-worker2"
echo
echo "[OK] Mixed workload demo finished"
