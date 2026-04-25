#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "========== Secret Delivery Demo =========="

echo
echo "[1] Apply node pools"
bash scripts/nodepool/apply.sh --reset-attestation

echo
echo "[2] Run attestation"
bash scripts/attestation/run.sh

echo
echo "[3] Apply secret resources"
bash scripts/secret/apply.sh

echo
echo "[4] Clean old secret demo pods"
bash scripts/secret/cleanup.sh

echo
echo "[5] Deploy secret delivery demo workloads"
bash scripts/secret/deploy.sh

echo
echo "[6] Secret delivery status"
bash scripts/secret/status.sh

echo
echo "[7] Validate secret delivery"
bash scripts/secret/validate.sh || true

echo
echo "[OK] Secret delivery demo finished"
