#!/usr/bin/env python3
import argparse
import json
import subprocess
import sys
import time
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
TEMPLATE_FILE = ROOT / "config" / "workload_templates.json"

def run(cmd, check=True, capture=False):
    if capture:
        return subprocess.run(cmd, text=True, stdout=subprocess.PIPE, stderr=subprocess.PIPE, check=check)
    print("[CMD]", " ".join(cmd))
    return subprocess.run(cmd, check=check)

def kubectl(args, check=True, capture=False):
    return run(["kubectl"] + args, check=check, capture=capture)

def load_templates():
    return json.loads(TEMPLATE_FILE.read_text())["templates"]

def list_templates(templates):
    print("========== Workload Templates ==========")
    print(f"{'NAME':24} {'NAMESPACE':22} {'POD':32} {'EXPECTED NODE':22} DESCRIPTION")
    for name, t in templates.items():
        print(f"{name:24} {t['namespace']:22} {t['podName']:32} {t.get('expectedNode','-'):22} {t.get('description','')}")

def ensure_tenants():
    manifest = ROOT / "manifests" / "tenants" / "base.yaml"
    if manifest.exists():
        kubectl(["apply", "-f", str(manifest)])

def ensure_secret():
    manifest = ROOT / "manifests" / "secrets" / "confidential-secret.yaml"
    if manifest.exists():
        kubectl(["apply", "-f", str(manifest)])

def wait_scheduled(namespace, pod, timeout=120):
    print(f"[Wait] waiting for {namespace}/{pod} to be scheduled, timeout={timeout}s")
    for _ in range(timeout):
        p = kubectl(["get", "pod", pod, "-n", namespace, "-o", "jsonpath={.spec.nodeName}"], check=False, capture=True)
        node = p.stdout.strip() if p.returncode == 0 else ""
        phase = ""
        q = kubectl(["get", "pod", pod, "-n", namespace, "-o", "jsonpath={.status.phase}"], check=False, capture=True)
        if q.returncode == 0:
            phase = q.stdout.strip()

        if node:
            print(f"[OK] {namespace}/{pod} scheduled to {node}, phase={phase}")
            return True
        time.sleep(1)

    print(f"[WARN] {namespace}/{pod} was not scheduled")
    kubectl(["describe", "pod", pod, "-n", namespace], check=False)
    return False

def get_pod_node(namespace, pod):
    p = kubectl(["get", "pod", pod, "-n", namespace, "-o", "jsonpath={.spec.nodeName}"], check=False, capture=True)
    return p.stdout.strip() if p.returncode == 0 else ""

def get_pod_phase(namespace, pod):
    p = kubectl(["get", "pod", pod, "-n", namespace, "-o", "jsonpath={.status.phase}"], check=False, capture=True)
    return p.stdout.strip() if p.returncode == 0 else ""

def deploy_one(name, templates, wait=True):
    if name not in templates:
        print(f"[ERROR] unknown workload template: {name}", file=sys.stderr)
        sys.exit(1)

    t = templates[name]

    if t.get("requiresTenant"):
        ensure_tenants()

    if t.get("requiresSecret"):
        ensure_secret()

    manifest = ROOT / t["manifest"]
    print(f"[Deploy] {name}: {t.get('description','')}")
    kubectl(["apply", "-f", str(manifest)])

    if wait:
        wait_scheduled(t["namespace"], t["podName"])

    status_one(name, templates)

def delete_one(name, templates):
    if name not in templates:
        print(f"[ERROR] unknown workload template: {name}", file=sys.stderr)
        sys.exit(1)

    t = templates[name]
    manifest = ROOT / t["manifest"]
    kubectl(["delete", "-f", str(manifest), "--ignore-not-found=true"], check=False)

def status_one(name, templates):
    t = templates[name]
    ns = t["namespace"]
    pod = t["podName"]
    print(f"========== Status: {name} ==========")
    kubectl(["get", "pod", pod, "-n", ns, "-o", "wide"], check=False)
    if get_pod_node(ns, pod) == "":
        print("[Hint] pod has not been scheduled yet; recent events:")
        kubectl(["get", "events", "-n", ns, "--sort-by=.lastTimestamp"], check=False)

def validate_one(name, templates):
    if name not in templates:
        print(f"[ERROR] unknown workload template: {name}", file=sys.stderr)
        sys.exit(1)

    t = templates[name]
    ns = t["namespace"]
    pod = t["podName"]
    expected = t.get("expectedNode")
    expected_failure = t.get("expectedFailure", False)

    node = get_pod_node(ns, pod)
    phase = get_pod_phase(ns, pod)

    print(f"========== Validate: {name} ==========")
    print(f"namespace={ns}")
    print(f"pod={pod}")
    print(f"phase={phase}")
    print(f"node={node or '<none>'}")

    if expected_failure:
        if phase != "Running":
            print("[PASS] expected failure workload is not Running")
            return 0
        print("[FAIL] expected failure workload is Running unexpectedly")
        return 1

    if expected and node == expected:
        print(f"[PASS] workload scheduled to expected node: {expected}")
        return 0

    print(f"[FAIL] expected node={expected}, actual={node or '<none>'}")
    kubectl(["describe", "pod", pod, "-n", ns], check=False)
    return 1

def main():
    parser = argparse.ArgumentParser(description="Workload template manager for confk8s.")
    parser.add_argument("command", choices=["list", "deploy", "delete", "status", "validate"])
    parser.add_argument("name", nargs="?", help="template name")
    parser.add_argument("--no-wait", action="store_true")
    args = parser.parse_args()

    templates = load_templates()

    groups = {
        "both": ["normal", "confidential"],
        "tenant-both": ["tenant-normal", "tenant-confidential"],
        "secret-demo": ["secret-confidential", "secret-illegal-normal"]
    }

    if args.command == "list":
        list_templates(templates)
        return

    if not args.name:
        print("[ERROR] template name required", file=sys.stderr)
        sys.exit(1)

    names = groups.get(args.name, [args.name])

    rc = 0
    for n in names:
        if args.command == "deploy":
            deploy_one(n, templates, wait=not args.no_wait)
        elif args.command == "delete":
            delete_one(n, templates)
        elif args.command == "status":
            status_one(n, templates)
        elif args.command == "validate":
            rc |= validate_one(n, templates)

    sys.exit(rc)

if __name__ == "__main__":
    main()
