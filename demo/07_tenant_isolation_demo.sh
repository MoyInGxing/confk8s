#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "========== Tenant Isolation Demo =========="

echo
echo "[0] Clean old tenant workloads"
bash scripts/tenant/cleanup.sh || true

echo
echo "[1] Apply node pools"
bash scripts/nodepool/apply.sh --reset-attestation

echo
echo "[2] Apply tenant isolation resources"
bash scripts/tenant/apply.sh

echo
echo "[3] Run attestation for confidential node"
bash scripts/attestation/run.sh

echo
echo "[4] Deploy tenant workloads"
bash scripts/tenant/deploy.sh both

echo
echo "[5] Show tenant status"
bash scripts/tenant/status.sh

echo
echo "[6] Validate tenant isolation"
bash scripts/tenant/validate.sh

echo
echo "[OK] Tenant isolation demo finished"
