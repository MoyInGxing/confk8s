#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

TYPE="${1:-list}"
shift || true

case "$TYPE" in
  list)
    python3 "$CONFk8S_ROOT/scripts/workload/template_manager.py" list
    ;;
  normal|confidential|both|tenant-normal|tenant-confidential|tenant-both|secret-confidential|secret-illegal-normal|secret-demo)
    python3 "$CONFk8S_ROOT/scripts/workload/template_manager.py" deploy "$TYPE" "$@"
    ;;
  *)
    echo "Usage:"
    echo "  bash scripts/workload/deploy.sh list"
    echo "  bash scripts/workload/deploy.sh normal"
    echo "  bash scripts/workload/deploy.sh confidential"
    echo "  bash scripts/workload/deploy.sh both"
    echo "  bash scripts/workload/deploy.sh tenant-normal"
    echo "  bash scripts/workload/deploy.sh tenant-confidential"
    echo "  bash scripts/workload/deploy.sh tenant-both"
    echo "  bash scripts/workload/deploy.sh secret-confidential"
    echo "  bash scripts/workload/deploy.sh secret-illegal-normal"
    echo "  bash scripts/workload/deploy.sh secret-demo"
    exit 1
    ;;
esac
