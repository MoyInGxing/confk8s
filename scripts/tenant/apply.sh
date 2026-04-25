#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

echo "========== Apply tenant isolation resources =========="
kubectl apply -f manifests/tenants/base.yaml

echo
echo "========== Namespaces =========="
kubectl get ns tenant-normal tenant-confidential --show-labels

echo
echo "========== ResourceQuota =========="
kubectl get resourcequota -n tenant-normal
kubectl get resourcequota -n tenant-confidential

echo
echo "========== ServiceAccounts =========="
kubectl get sa -n tenant-normal
kubectl get sa -n tenant-confidential

echo
echo "[OK] tenant isolation resources applied"
