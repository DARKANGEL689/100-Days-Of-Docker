#!/bin/bash
echo "[INIT] Adding CNCF Kyverno Helm Repository..."
helm repo add kyverno https://kyverno.github.io/kyverno/
helm repo update

echo "[DEPLOY] Provisioning Kyverno Admission Controller (Single-Replica Matrix Mode)..."
helm upgrade --install kyverno kyverno/kyverno \
  --namespace kyverno \
  --create-namespace \
  --set admissionController.replicas=1 \
  --set backgroundController.replicas=1 \
  --set cleanupController.replicas=1 \
  --set reportsController.replicas=1 \
  --wait

echo "[WAIT] Aligning Kyverno Admission Webhooks..."
kubectl wait --for=condition=ready pod -l app.kubernetes.io/component=admission-controller -n kyverno --timeout=120s

echo "[INIT] Creating Isolated Supply Chain Namespace..."
kubectl create namespace matrix-supply-chain --dry-run=client -o yaml | kubectl apply -f -

echo "[DEPLOY] Enforcing Cryptographic Cosign Verification ClusterPolicy..."
kubectl apply -f 1-kyverno-cosign-policy.yaml
sleep 5

echo "[DEPLOY] Admitting Cryptographically Signed Workload..."
kubectl apply -f 2-verified-agent-pod.yaml
sleep 5

echo "Supply Chain Admission Gate is ARMED. Unsigned and mutable containers are blocked at the API Server."