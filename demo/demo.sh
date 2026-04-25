#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT"

echo
echo "========== [0] Clean old pods =========="
kubectl delete pod normal-pod confidential-pod --ignore-not-found=true

echo
echo "========== [1] Initialize nodes =========="
bash scripts/init_nodes.sh

echo
echo "========== [2] Deploy normal pod =========="
kubectl apply -f workloads/normal-pod.yaml
kubectl wait --for=condition=Ready pod/normal-pod --timeout=60s || true
kubectl get pods -o wide

echo
echo "========== [3] Deploy confidential pod before attestation =========="
kubectl apply -f workloads/confidential-pod.yaml
sleep 5
kubectl get pods -o wide
echo
echo "[Expected] confidential-pod should be Pending because attested=false"
kubectl describe pod confidential-pod | tail -25 || true

echo
echo "========== [4] Run simulated remote attestation =========="
bash scripts/run_attestation.sh

echo
echo "========== [5] Recreate confidential pod after attestation =========="
kubectl delete pod confidential-pod --ignore-not-found=true
kubectl apply -f workloads/confidential-pod.yaml
kubectl wait --for=condition=Ready pod/confidential-pod --timeout=60s || true

echo
echo "========== [6] Final status =========="
kubectl get nodes --show-labels
echo
kubectl get pods -o wide

echo
echo "[OK] Demo finished."
