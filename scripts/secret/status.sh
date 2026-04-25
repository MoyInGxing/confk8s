#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

echo "========== Secrets =========="
kubectl get secret confidential-secret -n tenant-confidential || true
kubectl get secret confidential-secret -n tenant-normal || true

echo
echo "========== Secret Consumer Pods =========="
kubectl get pod confidential-secret-consumer -n tenant-confidential -o wide || true
kubectl get pod normal-illegal-secret-pod -n tenant-normal -o wide || true

echo
echo "========== Confidential Secret Consumer Spec =========="
kubectl get pod confidential-secret-consumer -n tenant-confidential -o jsonpath='{.spec.volumes}' 2>/dev/null || true
echo

echo
echo "========== Illegal Normal Pod Events =========="
kubectl describe pod normal-illegal-secret-pod -n tenant-normal 2>/dev/null | tail -40 || true
