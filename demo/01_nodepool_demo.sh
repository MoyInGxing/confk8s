#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "========== NodePool Demo =========="
bash scripts/nodepool/apply.sh --reset-attestation
echo
bash scripts/nodepool/status.sh
echo
bash scripts/nodepool/validate.sh

echo
echo "[OK] NodePool demo finished"
