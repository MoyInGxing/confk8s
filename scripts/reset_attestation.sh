#!/usr/bin/env bash
set -euo pipefail

CONF_NODE="${CONF_NODE:-thesis-lab-worker2}"

kubectl label node "$CONF_NODE" thesis.nankai/attested=false --overwrite
kubectl annotate node "$CONF_NODE" thesis.nankai/attestation-result=reset --overwrite
kubectl annotate node "$CONF_NODE" thesis.nankai/attestation-reason="manual reset" --overwrite
kubectl annotate node "$CONF_NODE" thesis.nankai/attestation-time="$(date -Iseconds)" --overwrite

echo "[OK] $CONF_NODE attested=false"
