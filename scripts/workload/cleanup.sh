#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

kubectl delete pod normal-pod confidential-pod unauthorized-pod --ignore-not-found=true
echo "[OK] demo workloads cleaned"
