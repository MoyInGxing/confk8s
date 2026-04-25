#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

TYPE="${1:-both}"

python3 "$CONFk8S_ROOT/scripts/workload/template_manager.py" delete "$TYPE" || true
