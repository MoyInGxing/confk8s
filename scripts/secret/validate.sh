#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

fail=0

pass() { echo "[PASS] $1"; }
fail_msg() { echo "[FAIL] $1"; fail=1; }

echo "========== Secret Delivery Validation =========="

if kubectl get secret confidential-secret -n tenant-confidential >/dev/null 2>&1; then
  pass "confidential-secret exists in tenant-confidential"
else
  fail_msg "confidential-secret missing in tenant-confidential"
fi

if kubectl get secret confidential-secret -n tenant-normal >/dev/null 2>&1; then
  fail_msg "confidential-secret should not exist in tenant-normal"
else
  pass "confidential-secret does not exist in tenant-normal"
fi

NORMAL_CROSS="$(kubectl auth can-i get secret confidential-secret --as=system:serviceaccount:tenant-normal:normal-tenant-sa -n tenant-confidential 2>/dev/null || echo no)"
CONF_ACCESS="$(kubectl auth can-i get secret confidential-secret --as=system:serviceaccount:tenant-confidential:confidential-tenant-sa -n tenant-confidential 2>/dev/null || echo no)"

[ "$NORMAL_CROSS" = "no" ] && pass "normal tenant cannot access confidential secret" || fail_msg "normal tenant can access confidential secret unexpectedly"
[ "$CONF_ACCESS" = "yes" ] && pass "confidential tenant can access confidential secret" || fail_msg "confidential tenant cannot access confidential secret"

CONF_NODE_ACTUAL="$(kubectl get pod confidential-secret-consumer -n tenant-confidential -o jsonpath='{.spec.nodeName}' 2>/dev/null || true)"
if [ "$CONF_NODE_ACTUAL" = "$CONF_NODE" ]; then
  pass "confidential secret consumer scheduled to confidential node"
else
  fail_msg "confidential secret consumer expected node=$CONF_NODE actual=${CONF_NODE_ACTUAL:-<none>}"
fi

ILLEGAL_PHASE="$(kubectl get pod normal-illegal-secret-pod -n tenant-normal -o jsonpath='{.status.phase}' 2>/dev/null || true)"
ILLEGAL_READY="$(kubectl get pod normal-illegal-secret-pod -n tenant-normal -o jsonpath='{.status.containerStatuses[0].ready}' 2>/dev/null || true)"

if [ "$ILLEGAL_READY" != "true" ]; then
  pass "normal illegal secret pod is not Ready"
else
  fail_msg "normal illegal secret pod became Ready unexpectedly"
fi

echo
if [ "$fail" -eq 0 ]; then
  echo "[OK] secret delivery validation passed"
else
  echo "[ERROR] secret delivery validation failed"
  exit 1
fi
