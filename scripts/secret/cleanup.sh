#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

kubectl delete pod confidential-secret-consumer -n tenant-confidential --ignore-not-found=true
kubectl delete pod normal-illegal-secret-pod -n tenant-normal --ignore-not-found=true

echo "[OK] secret demo pods cleaned"
