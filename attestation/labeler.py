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
