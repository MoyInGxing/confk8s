#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

echo "========== Apply tenant and confidential secret =========="
kubectl apply -f manifests/tenants/base.yaml
kubectl apply -f manifests/secrets/confidential-secret.yaml

echo
echo "========== Secret Location =========="
kubectl get secret confidential-secret -n tenant-confidential
kubectl get secret confidential-secret -n tenant-normal || true

echo
echo "[OK] confidential secret applied"
