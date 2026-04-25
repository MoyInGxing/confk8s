#!/usr/bin/env bash
source "$(dirname "$0")/../lib/common.sh"

kubectl label node "$CONF_NODE" thesis.nankai/attested=false --overwrite
kubectl annotate node "$CONF_NODE" thesis.nankai/attestation-result=reset --overwrite
kubectl annotate node "$CONF_NODE" thesis.nankai/attestation-reason="manual reset" --overwrite
kubectl annotate node "$CONF_NODE" thesis.nankai/attestation-time="$(date -Iseconds)" --overwrite

echo "[OK] $CONF_NODE attested=false"
