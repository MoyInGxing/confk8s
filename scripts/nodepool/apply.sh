#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

python3 "$CONFk8S_ROOT/scripts/nodepool/manager.py" apply "$@"
