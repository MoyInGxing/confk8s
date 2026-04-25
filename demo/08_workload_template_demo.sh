#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "========== Workload Template Demo =========="

echo
echo "[1] List templates"
bash scripts/workload/deploy.sh list

echo
echo "[2] Apply node pools and tenant resources"
bash scripts/nodepool/apply.sh --reset-attestation
kubectl apply -f manifests/tenants/base.yaml

echo
echo "[3] Run attestation"
bash scripts/attestation/run.sh

echo
echo "[4] Deploy normal + confidential templates"
bash scripts/workload/delete.sh both || true
bash scripts/workload/deploy.sh both

echo
echo "[5] Deploy tenant templates"
bash scripts/workload/delete.sh tenant-both || true
bash scripts/workload/deploy.sh tenant-both

echo
echo "[6] Validate"
bash scripts/workload/validate.sh both || true
bash scripts/workload/validate.sh tenant-both || true

echo
echo "[OK] Workload template demo finished"
