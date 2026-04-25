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
