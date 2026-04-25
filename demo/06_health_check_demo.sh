#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "========== Health Check Demo =========="
bash scripts/system/health_check.sh

echo
echo "[OK] Health check demo finished"
