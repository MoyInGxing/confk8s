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
