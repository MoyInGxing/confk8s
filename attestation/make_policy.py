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
