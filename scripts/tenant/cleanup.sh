#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

kubectl delete pod normal-tenant-pod -n tenant-normal --ignore-not-found=true
kubectl delete pod confidential-tenant-pod -n tenant-confidential --ignore-not-found=true

echo "[OK] tenant demo pods cleaned"
