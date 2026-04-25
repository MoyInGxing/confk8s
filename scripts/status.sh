#!/usr/bin/env bash
set -euo pipefail

echo "========== Nodes =========="
kubectl get nodes -o wide

echo
echo "========== Node Labels =========="
kubectl get nodes --show-labels

echo
echo "========== Pods =========="
kubectl get pods -o wide

echo
echo "========== Confidential Node Attestation =========="
kubectl describe node thesis-lab-worker2 | grep -A10 "Annotations" || true
kubectl describe node thesis-lab-worker2 | grep -A5 "Taints" || true
