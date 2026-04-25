#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

echo "========== Workloads =========="
kubectl get pods -o wide

echo
echo "========== Recent Events =========="
kubectl get events --sort-by=.lastTimestamp | tail -30
