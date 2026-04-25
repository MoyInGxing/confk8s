#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo "confk8s demo launcher"
echo
echo "Usage:"
echo "  bash demo/demo.sh full"
echo "  bash demo/demo.sh nodepool"
echo "  bash demo/demo.sh attest-success"
echo "  bash demo/demo.sh attest-fail"
echo "  bash demo/demo.sh mixed"
echo "  bash demo/demo.sh isolation"
echo "  bash demo/demo.sh health"
echo "  bash demo/demo.sh tenant"
echo "  bash demo/demo.sh workload"
echo "  bash demo/demo.sh secret"
echo

CASE="${1:-full}"

case "$CASE" in
  full)
    bash demo/00_full_demo.sh
    ;;
  nodepool)
    bash demo/01_nodepool_demo.sh
    ;;
  attest-success)
    bash demo/02_attestation_success_demo.sh
    ;;
  attest-fail)
    bash demo/03_attestation_failure_demo.sh
    ;;
  mixed)
    bash demo/04_mixed_workload_demo.sh
    ;;
  isolation)
    bash demo/05_isolation_demo.sh
    ;;
  health)
    bash demo/06_health_check_demo.sh
    ;;

  tenant)
    bash demo/07_tenant_isolation_demo.sh
    ;;

  workload)
    bash demo/08_workload_template_demo.sh
    ;;

  secret)
    bash demo/09_secret_delivery_demo.sh
    ;;
  *)
    echo "Unknown demo: $CASE"
    exit 1
    ;;
esac
