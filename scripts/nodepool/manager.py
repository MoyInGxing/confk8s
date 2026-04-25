#!/usr/bin/env python3
import argparse
import json
import subprocess
import sys
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
DEFAULT_CONFIG = ROOT / "config" / "nodepools.json"


def run(cmd, check=True, capture=False):
    import time

    if capture:
        last = None
        for i in range(5):
            p = subprocess.run(
                cmd,
                check=False,
                text=True,
                stdout=subprocess.PIPE,
                stderr=subprocess.PIPE
            )
            if p.returncode == 0:
                return p

            last = p
            print(f"[WARN] command failed, retry {i + 1}/5: {' '.join(cmd)}", file=sys.stderr)
            if p.stderr:
                print(p.stderr.strip(), file=sys.stderr)
            time.sleep(2)

        if check:
            raise subprocess.CalledProcessError(
                last.returncode,
                cmd,
                output=last.stdout,
                stderr=last.stderr
            )
        return last

    print("[CMD]", " ".join(cmd))
    return subprocess.run(cmd, check=check)


def load_config(path):
    with open(path, "r", encoding="utf-8") as f:
        return json.load(f)


def get_node_json(node=None):
    cmd = ["kubectl", "get", "node"]
    if node:
        cmd.append(node)
    cmd += ["-o", "json"]
    p = run(cmd, capture=True)
    return json.loads(p.stdout)


def get_all_nodes():
    data = get_node_json()
    return {item["metadata"]["name"]: item for item in data.get("items", [])}


def node_ready(node_obj):
    conditions = node_obj.get("status", {}).get("conditions", [])
    for c in conditions:
        if c.get("type") == "Ready":
            return c.get("status") == "True"
    return False


def taints_of(node_obj):
    return node_obj.get("spec", {}).get("taints", []) or []


def has_taint(node_obj, expected):
    for t in taints_of(node_obj):
        if t.get("key") != expected.get("key"):
            continue
        if expected.get("effect") and t.get("effect") != expected.get("effect"):
            continue
        if "value" in expected and t.get("value") != expected.get("value"):
            continue
        return True
    return False


def label_node(node, key, value, overwrite=True):
    cmd = ["kubectl", "label", "node", node, f"{key}={value}"]
    if overwrite:
        cmd.append("--overwrite")
    run(cmd)


def annotate_node(node, key, value):
    run(["kubectl", "annotate", "node", node, f"{key}={value}", "--overwrite"])


def apply_taint(node, taint):
    key = taint["key"]
    value = taint.get("value")
    effect = taint["effect"]
    if value is None or value == "":
        spec = f"{key}:{effect}"
    else:
        spec = f"{key}={value}:{effect}"
    run(["kubectl", "taint", "node", node, spec, "--overwrite"])


def remove_taint(node, taint):
    key = taint["key"]
    effect = taint.get("effect")
    if effect:
        spec = f"{key}:{effect}-"
    else:
        spec = f"{key}-"
    run(["kubectl", "taint", "node", node, spec], check=False)


def apply_nodepools(config, reset_attestation=False):
    all_nodes = get_all_nodes()
    now = datetime.now(timezone.utc).isoformat()

    for pool in config["nodePools"]:
        print(f"\n========== Applying node pool: {pool['name']} ({pool['type']}) ==========")

        for node in pool["nodes"]:
            if node not in all_nodes:
                print(f"[ERROR] node not found: {node}", file=sys.stderr)
                sys.exit(1)

            print(f"\n[Node] {node}")

            for t in pool.get("removeTaints", []):
                remove_taint(node, t)

            for k, v in pool.get("labels", {}).items():
                label_node(node, k, v)

            current = get_node_json(node)
            current_labels = current.get("metadata", {}).get("labels", {}) or {}

            for k, v in pool.get("initialLabels", {}).items():
                if reset_attestation or k not in current_labels:
                    label_node(node, k, v)

            for t in pool.get("taints", []):
                apply_taint(node, t)

            annotate_node(node, "thesis.nankai/nodepool-name", pool["name"])
            annotate_node(node, "thesis.nankai/nodepool-type", pool["type"])
            annotate_node(node, "thesis.nankai/nodepool-applied-at", now)

            print(f"[OK] node {node} configured as {pool['name']}")

    print("\n[OK] all node pools applied")


def status(config):
    all_nodes = get_all_nodes()
    print("========== NodePool Status ==========")
    print(f"{'NODE':30} {'READY':8} {'POOL':22} {'ROLE':16} {'CONF':8} {'ATTESTED':10} {'TAINTS'}")

    for node_name, node in all_nodes.items():
        labels = node.get("metadata", {}).get("labels", {}) or {}
        taints = taints_of(node)
        taints_str = ",".join(
            [
                f"{t.get('key')}={t.get('value', '')}:{t.get('effect')}"
                for t in taints
            ]
        ) or "-"

        print(
            f"{node_name:30} "
            f"{str(node_ready(node)):8} "
            f"{labels.get('thesis.nankai/node-pool', '-'):22} "
            f"{labels.get('thesis.nankai/node-role', '-'):16} "
            f"{labels.get('thesis.nankai/confidential', '-'):8} "
            f"{labels.get('thesis.nankai/attested', '-'):10} "
            f"{taints_str}"
        )


def validate(config):
    all_nodes = get_all_nodes()
    errors = []

    for pool in config["nodePools"]:
        for node_name in pool["nodes"]:
            node = all_nodes.get(node_name)
            if not node:
                errors.append(f"node missing: {node_name}")
                continue

            if not node_ready(node):
                errors.append(f"node not Ready: {node_name}")

            labels = node.get("metadata", {}).get("labels", {}) or {}

            for k, v in pool.get("labels", {}).items():
                if labels.get(k) != v:
                    errors.append(f"{node_name}: label mismatch {k}, expected={v}, actual={labels.get(k)}")

            for k in pool.get("initialLabels", {}).keys():
                if k not in labels:
                    errors.append(f"{node_name}: initial label missing {k}")

            for t in pool.get("taints", []):
                if not has_taint(node, t):
                    errors.append(f"{node_name}: taint missing {t}")

    if errors:
        print("========== NodePool Validation: FAIL ==========")
        for e in errors:
            print("[FAIL]", e)
        sys.exit(1)

    print("========== NodePool Validation: PASS ==========")
    print("[OK] all configured node pools are valid")


def show_config(config):
    print(json.dumps(config, indent=2, ensure_ascii=False))


def main():
    parser = argparse.ArgumentParser(description="Lightweight node pool manager for confk8s.")
    parser.add_argument("command", choices=["apply", "status", "validate", "show-config"])
    parser.add_argument("--config", default=str(DEFAULT_CONFIG))
    parser.add_argument("--reset-attestation", action="store_true", help="Reset initial labels such as attested=false.")
    args = parser.parse_args()

    config = load_config(args.config)

    if args.command == "apply":
        apply_nodepools(config, reset_attestation=args.reset_attestation)
    elif args.command == "status":
        status(config)
    elif args.command == "validate":
        validate(config)
    elif args.command == "show-config":
        show_config(config)


if __name__ == "__main__":
    main()
