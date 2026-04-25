#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

echo "========== Tenant Namespaces =========="
kubectl get ns tenant-normal tenant-confidential --show-labels

echo
echo "========== Tenant Quotas =========="
kubectl describe quota -n tenant-normal
echo
kubectl describe quota -n tenant-confidential

echo
echo "========== Tenant Pods =========="
kubectl get pods -n tenant-normal -o wide
kubectl get pods -n tenant-confidential -o wide

echo
echo "========== Tenant Secrets =========="
kubectl get secrets -n tenant-normal || true
kubectl get secrets -n tenant-confidential || true

echo
echo "========== RBAC Check =========="
echo "[normal tenant] can get pods in tenant-normal:"
kubectl auth can-i get pods \
  --as=system:serviceaccount:tenant-normal:normal-tenant-sa \
  -n tenant-normal

echo "[normal tenant] can get secret in tenant-confidential:"
kubectl auth can-i get secret confidential-secret \
  --as=system:serviceaccount:tenant-normal:normal-tenant-sa \
  -n tenant-confidential

echo "[confidential tenant] can get secret in tenant-confidential:"
kubectl auth can-i get secret confidential-secret \
  --as=system:serviceaccount:tenant-confidential:confidential-tenant-sa \
  -n tenant-confidential
