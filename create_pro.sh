cat > config/baseline.txt <<'EOF'
trusted-node-profile: thesis-lab-worker2
tee-type: SIM-TEE
runtime: kind-containerd
kubernetes-node: confidential-worker
policy-version: v1
EOF

cat > config/attestor_secret.txt <<'EOF'
demo-attestation-secret-for-thesis
EOF
chmod 600 config/attestor_secret.txt

cat > attestation/make_policy.py <<'PY'
#!/usr/bin/env python3
import argparse
import hashlib
import json
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    h.update(path.read_bytes())
    return h.hexdigest()

def main():
    parser = argparse.ArgumentParser(description="Generate simulated attestation policy.")
    parser.add_argument("--node", default="thesis-lab-worker2")
    parser.add_argument("--out", default=str(ROOT / "config" / "policy.json"))
    args = parser.parse_args()

    baseline = ROOT / "config" / "baseline.txt"

    policy = {
        "allowedNode": args.node,
        "expectedTeeType": "SIM-TEE",
        "expectedAgentVersion": "v1.0",
        "baselineFile": "config/baseline.txt",
        "expectedMeasurement": sha256_file(baseline),
        "secretFile": "config/attestor_secret.txt",
        "maxEvidenceAgeSeconds": 300,
        "createdAt": datetime.now(timezone.utc).isoformat()
    }

    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(policy, indent=2, ensure_ascii=False) + "\n")
    print(f"[OK] policy generated: {out}")
    print(f"[OK] expectedMeasurement={policy['expectedMeasurement']}")

if __name__ == "__main__":
    main()
PY

cat > attestation/attestor.py <<'PY'
#!/usr/bin/env python3
import argparse
import hashlib
import hmac
import json
import secrets
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def sha256_file(path: Path) -> str:
    h = hashlib.sha256()
    h.update(path.read_bytes())
    return h.hexdigest()

def canonical(obj) -> bytes:
    return json.dumps(obj, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode()

def main():
    parser = argparse.ArgumentParser(description="Generate simulated TEE attestation evidence.")
    parser.add_argument("--node", default="thesis-lab-worker2")
    parser.add_argument("--policy", default=str(ROOT / "config" / "policy.json"))
    parser.add_argument("--out", default=str(ROOT / "logs" / "evidence.json"))
    parser.add_argument("--tamper-measurement", action="store_true", help="Generate bad measurement for negative test.")
    args = parser.parse_args()

    policy = json.loads(Path(args.policy).read_text())
    baseline_path = ROOT / policy["baselineFile"]
    secret_path = ROOT / policy["secretFile"]

    measurement = sha256_file(baseline_path)
    if args.tamper_measurement:
        measurement = "bad-" + measurement[4:]

    payload = {
        "nodeName": args.node,
        "teeType": "SIM-TEE",
        "agentVersion": "v1.0",
        "nonce": secrets.token_hex(16),
        "timestamp": datetime.now(timezone.utc).isoformat().replace("+00:00", "Z"),
        "measurement": measurement,
        "quoteType": "SIMULATED-HMAC-QUOTE"
    }

    secret = secret_path.read_bytes().strip()
    signature = hmac.new(secret, canonical(payload), hashlib.sha256).hexdigest()

    evidence = dict(payload)
    evidence["signature"] = signature

    out = Path(args.out)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(evidence, indent=2, ensure_ascii=False) + "\n")

    print(f"[OK] evidence generated: {out}")
    print(f"[OK] node={payload['nodeName']}")
    print(f"[OK] measurement={payload['measurement']}")

if __name__ == "__main__":
    main()
PY

cat > attestation/labeler.py <<'PY'
#!/usr/bin/env python3
import argparse
import subprocess
from datetime import datetime, timezone

PREFIX = "thesis.nankai"

def kubectl(args):
    cmd = ["kubectl"] + args
    print("[CMD]", " ".join(cmd))
    subprocess.run(cmd, check=True)

def main():
    parser = argparse.ArgumentParser(description="Update Kubernetes node attestation labels.")
    parser.add_argument("--node", required=True)
    parser.add_argument("--result", choices=["pass", "fail"], required=True)
    parser.add_argument("--reason", default="")
    args = parser.parse_args()

    attested = "true" if args.result == "pass" else "false"
    now = datetime.now(timezone.utc).isoformat()

    kubectl([
        "label", "node", args.node,
        f"{PREFIX}/attested={attested}",
        "--overwrite"
    ])

    kubectl([
        "annotate", "node", args.node,
        f"{PREFIX}/attestation-result={args.result}",
        "--overwrite"
    ])

    kubectl([
        "annotate", "node", args.node,
        f"{PREFIX}/attestation-time={now}",
        "--overwrite"
    ])

    if args.reason:
        safe_reason = args.reason[:200].replace("\n", " ")
        kubectl([
            "annotate", "node", args.node,
            f"{PREFIX}/attestation-reason={safe_reason}",
            "--overwrite"
        ])

    print(f"[OK] node={args.node} attested={attested}")

if __name__ == "__main__":
    main()
PY

cat > attestation/verifier.py <<'PY'
#!/usr/bin/env python3
import argparse
import hashlib
import hmac
import json
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

def canonical(obj) -> bytes:
    return json.dumps(obj, sort_keys=True, separators=(",", ":"), ensure_ascii=False).encode()

def parse_ts(ts: str):
    return datetime.fromisoformat(ts.replace("Z", "+00:00"))

def main():
    parser = argparse.ArgumentParser(description="Verify simulated TEE evidence and label Kubernetes node.")
    parser.add_argument("--policy", default=str(ROOT / "config" / "policy.json"))
    parser.add_argument("--evidence", default=str(ROOT / "logs" / "evidence.json"))
    parser.add_argument("--result", default=str(ROOT / "logs" / "result.json"))
    parser.add_argument("--no-label", action="store_true")
    args = parser.parse_args()

    policy = json.loads(Path(args.policy).read_text())
    evidence = json.loads(Path(args.evidence).read_text())

    failures = []

    if evidence.get("nodeName") != policy["allowedNode"]:
        failures.append(f"nodeName mismatch: {evidence.get('nodeName')} != {policy['allowedNode']}")

    if evidence.get("teeType") != policy["expectedTeeType"]:
        failures.append(f"teeType mismatch: {evidence.get('teeType')} != {policy['expectedTeeType']}")

    if evidence.get("agentVersion") != policy["expectedAgentVersion"]:
        failures.append(f"agentVersion mismatch: {evidence.get('agentVersion')} != {policy['expectedAgentVersion']}")

    if evidence.get("measurement") != policy["expectedMeasurement"]:
        failures.append("measurement mismatch")

    try:
        ts = parse_ts(evidence["timestamp"])
        now = datetime.now(timezone.utc)
        age = (now - ts).total_seconds()
        if age < -60:
            failures.append("evidence timestamp is in the future")
        if age > int(policy["maxEvidenceAgeSeconds"]):
            failures.append(f"evidence expired: age={age:.1f}s")
    except Exception as e:
        failures.append(f"bad timestamp: {e}")

    signature = evidence.get("signature", "")
    payload = dict(evidence)
    payload.pop("signature", None)

    secret_path = ROOT / policy["secretFile"]
    secret = secret_path.read_bytes().strip()
    expected_sig = hmac.new(secret, canonical(payload), hashlib.sha256).hexdigest()

    if not hmac.compare_digest(signature, expected_sig):
        failures.append("signature mismatch")

    passed = len(failures) == 0
    result = {
        "result": "pass" if passed else "fail",
        "nodeName": evidence.get("nodeName"),
        "failures": failures
    }

    out = Path(args.result)
    out.parent.mkdir(parents=True, exist_ok=True)
    out.write_text(json.dumps(result, indent=2, ensure_ascii=False) + "\n")

    print(json.dumps(result, indent=2, ensure_ascii=False))

    if not args.no_label:
        reason = "ok" if passed else "; ".join(failures)
        subprocess.run([
            sys.executable,
            str(ROOT / "attestation" / "labeler.py"),
            "--node", evidence.get("nodeName", policy["allowedNode"]),
            "--result", "pass" if passed else "fail",
            "--reason", reason
        ], check=True)

    sys.exit(0 if passed else 1)

if __name__ == "__main__":
    main()
PY

cat > scripts/init_nodes.sh <<'SH'
#!/usr/bin/env bash
set -euo pipefail

NORMAL_NODE="${NORMAL_NODE:-thesis-lab-worker}"
CONF_NODE="${CONF_NODE:-thesis-lab-worker2}"

echo "[1/4] check nodes"
kubectl get node "$NORMAL_NODE" >/dev/null
kubectl get node "$CONF_NODE" >/dev/null

echo "[2/4] label normal node: $NORMAL_NODE"
kubectl label node "$NORMAL_NODE" thesis.nankai/node-role=normal --overwrite

echo "[3/4] label confidential node: $CONF_NODE"
kubectl label node "$CONF_NODE" thesis.nankai/node-role=confidential --overwrite
kubectl label node "$CONF_NODE" thesis.nankai/confidential=true --overwrite
kubectl label node "$CONF_NODE" thesis.nankai/attested=false --overwrite

echo "[4/4] taint confidential node"
kubectl taint node "$CONF_NODE" thesis.nankai/confidential=true:NoSchedule --overwrite || true

kubectl annotate node "$CONF_NODE" thesis.nankai/attestation-result=reset --overwrite
kubectl annotate node "$CONF_NODE" thesis.nankai/attestation-reason="initialized as unattested" --overwrite

echo "[OK] nodes initialized"
kubectl get nodes --show-labels
SH

cat > scripts/reset_attestation.sh <<'SH'
#!/usr/bin/env bash
set -euo pipefail

CONF_NODE="${CONF_NODE:-thesis-lab-worker2}"

kubectl label node "$CONF_NODE" thesis.nankai/attested=false --overwrite
kubectl annotate node "$CONF_NODE" thesis.nankai/attestation-result=reset --overwrite
kubectl annotate node "$CONF_NODE" thesis.nankai/attestation-reason="manual reset" --overwrite
kubectl annotate node "$CONF_NODE" thesis.nankai/attestation-time="$(date -Iseconds)" --overwrite

echo "[OK] $CONF_NODE attested=false"
SH

cat > scripts/run_attestation.sh <<'SH'
#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NODE="${NODE:-thesis-lab-worker2}"

echo "[1/3] generate evidence"
python3 "$ROOT/attestation/attestor.py" \
  --node "$NODE" \
  --out "$ROOT/logs/evidence.json" \
  "$@"

echo "[2/3] verify evidence and update node label"
python3 "$ROOT/attestation/verifier.py" \
  --evidence "$ROOT/logs/evidence.json" \
  --result "$ROOT/logs/result.json"

echo "[3/3] current node status"
kubectl get node "$NODE" --show-labels
kubectl describe node "$NODE" | grep -A8 "Annotations" || true

echo "[OK] attestation finished"
SH

cat > scripts/status.sh <<'SH'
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
SH

cat > workloads/normal-pod.yaml <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: normal-pod
  labels:
    app: normal-demo
spec:
  nodeSelector:
    thesis.nankai/node-role: normal
  containers:
    - name: normal
      image: registry.k8s.io/pause:3.10
      imagePullPolicy: IfNotPresent
YAML

cat > workloads/confidential-pod.yaml <<'YAML'
apiVersion: v1
kind: Pod
metadata:
  name: confidential-pod
  labels:
    app: confidential-demo
spec:
  nodeSelector:
    thesis.nankai/confidential: "true"
    thesis.nankai/attested: "true"
  tolerations:
    - key: "thesis.nankai/confidential"
      operator: "Equal"
      value: "true"
      effect: "NoSchedule"
  containers:
    - name: confidential
      image: registry.k8s.io/pause:3.10
      imagePullPolicy: IfNotPresent
YAML

cat > demo/demo.sh <<'SH'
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
SH

cat > README.md <<'MD'
# confk8s

本科毕设模拟原型：基于 kind 三节点集群实现“机密节点池 + 模拟远程证明 + 可信调度”。

## 核心流程

1. 初始化普通节点与机密节点。
2. 机密节点初始 `thesis.nankai/attested=false`。
3. 机密 Pod 要求 `confidential=true` 且 `attested=true`。
4. 证明前，机密 Pod Pending。
5. 模拟远程证明通过后，系统将机密节点标记为 `attested=true`。
6. 机密 Pod 成功调度到机密节点。

## 常用命令

```bash
bash scripts/init_nodes.sh
kubectl apply -f workloads/normal-pod.yaml
kubectl apply -f workloads/confidential-pod.yaml
bash scripts/run_attestation.sh
bash demo/demo.sh
bash scripts/status.sh
