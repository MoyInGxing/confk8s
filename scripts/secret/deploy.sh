#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

echo "========== Deploy secret delivery demo workloads =========="

echo
echo "[1] Ensure tenant and secret resources"
bash scripts/secret/apply.sh

echo
echo "[2] Deploy confidential secret consumer"
bash scripts/workload/deploy.sh secret-confidential

echo
echo "[3] Deploy illegal normal secret pod"
bash scripts/workload/deploy.sh secret-illegal-normal || true

echo
echo "[OK] secret delivery demo workloads submitted"
