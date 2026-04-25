#!/usr/bin/env bash
set -euo pipefail

CONFk8S_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

NORMAL_NODE="${NORMAL_NODE:-thesis-lab-worker}"
CONF_NODE="${CONF_NODE:-thesis-lab-worker2}"

cd "$CONFk8S_ROOT"
