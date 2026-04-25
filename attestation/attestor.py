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
