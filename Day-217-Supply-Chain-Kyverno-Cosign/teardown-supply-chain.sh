#!/bin/bash
echo "Executing clean teardown of Day 217 Architecture..."
kubectl delete -f 2-verified-agent-pod.yaml --ignore-not-found
kubectl delete -f 1-kyverno-cosign-policy.yaml --ignore-not-found
kubectl delete namespace matrix-supply-chain --ignore-not-found
helm uninstall kyverno -n kyverno 2>/dev/null || true
kubectl delete namespace kyverno --ignore-not-found
echo "Teardown complete. Supply chain admission webhooks detached."