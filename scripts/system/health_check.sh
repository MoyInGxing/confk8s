#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

fail=0

check() {
  local desc="$1"
  shift
  if "$@" >/dev/null 2>&1; then
    echo "[PASS] $desc"
  else
    echo "[FAIL] $desc"
    fail=1
  fi
}

echo "========== confk8s Health Check =========="

check "normal node exists" kubectl get node "$NORMAL_NODE"
check "confidential node exists" kubectl get node "$CONF_NODE"

NORMAL_ROLE="$(kubectl get node "$NORMAL_NODE" -o jsonpath='{.metadata.labels.thesis\.nankai/node-role}' 2>/dev/null || true)"
CONF_ROLE="$(kubectl get node "$CONF_NODE" -o jsonpath='{.metadata.labels.thesis\.nankai/node-role}' 2>/dev/null || true)"
CONF_FLAG="$(kubectl get node "$CONF_NODE" -o jsonpath='{.metadata.labels.thesis\.nankai/confidential}' 2>/dev/null || true)"

[ "$NORMAL_ROLE" = "normal" ] && echo "[PASS] normal node label correct" || { echo "[FAIL] normal node label incorrect"; fail=1; }
[ "$CONF_ROLE" = "confidential" ] && echo "[PASS] confidential node role correct" || { echo "[FAIL] confidential node role incorrect"; fail=1; }
[ "$CONF_FLAG" = "true" ] && echo "[PASS] confidential node flag correct" || { echo "[FAIL] confidential node flag incorrect"; fail=1; }

if kubectl describe node "$CONF_NODE" | grep -q 'thesis.nankai/confidential=true:NoSchedule'; then
  echo "[PASS] confidential node taint exists"
else
  echo "[FAIL] confidential node taint missing"
  fail=1
fi

python3 "$CONFk8S_ROOT/scripts/nodepool/manager.py" validate || fail=1

echo
if [ "$fail" -eq 0 ]; then
  echo "[OK] health check passed"
else
  echo "[ERROR] health check failed"
  exit 1
fi
