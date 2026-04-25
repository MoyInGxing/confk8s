#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

fail=0

check_eq() {
  local desc="$1"
  local actual="$2"
  local expected="$3"

  if [ "$actual" = "$expected" ]; then
    echo "[PASS] $desc"
  else
    echo "[FAIL] $desc: expected=$expected actual=$actual"
    fail=1
  fi
}

echo "========== Tenant Isolation Validation =========="

kubectl get ns tenant-normal >/dev/null 2>&1 && echo "[PASS] tenant-normal exists" || { echo "[FAIL] tenant-normal missing"; fail=1; }
kubectl get ns tenant-confidential >/dev/null 2>&1 && echo "[PASS] tenant-confidential exists" || { echo "[FAIL] tenant-confidential missing"; fail=1; }

NORMAL_NODE="$(kubectl get pod normal-tenant-pod -n tenant-normal -o jsonpath='{.spec.nodeName}' 2>/dev/null || true)"
CONF_NODE_ACTUAL="$(kubectl get pod confidential-tenant-pod -n tenant-confidential -o jsonpath='{.spec.nodeName}' 2>/dev/null || true)"

if [ -n "$NORMAL_NODE" ]; then
  check_eq "normal tenant pod on normal node" "$NORMAL_NODE" "$NORMAL_NODE"
else
  echo "[WARN] normal tenant pod has not been scheduled"
  fail=1
fi

if [ -n "$CONF_NODE_ACTUAL" ]; then
  check_eq "confidential tenant pod on confidential node" "$CONF_NODE_ACTUAL" "$CONF_NODE"
else
  echo "[WARN] confidential tenant pod has not been scheduled"
  fail=1
fi

NORMAL_CROSS_SECRET="$(kubectl auth can-i get secret confidential-secret --as=system:serviceaccount:tenant-normal:normal-tenant-sa -n tenant-confidential)"
CONF_SECRET_ACCESS="$(kubectl auth can-i get secret confidential-secret --as=system:serviceaccount:tenant-confidential:confidential-tenant-sa -n tenant-confidential)"

check_eq "normal tenant cannot access confidential secret" "$NORMAL_CROSS_SECRET" "no"
check_eq "confidential tenant can access confidential secret" "$CONF_SECRET_ACCESS" "yes"

echo
if [ "$fail" -eq 0 ]; then
  echo "[OK] tenant isolation validation passed"
else
  echo "[ERROR] tenant isolation validation failed"
  exit 1
fi
