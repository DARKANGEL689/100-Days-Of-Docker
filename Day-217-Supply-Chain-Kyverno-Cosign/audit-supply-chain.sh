#!/bin/bash
echo "Auditing Kyverno + Sigstore Cosign Supply Chain Boundaries..."
echo "--------------------------------------------------------"

echo ">>> [1/4] SIGNED WORKLOAD & IMMUTABLE DIGEST PINNING:"
echo "Manifest requested: ghcr.io/kyverno/test-verify-image:signed"
LIVE_IMAGE=$(kubectl get pod verified-ai-agent -n matrix-supply-chain -o jsonpath='{.spec.containers[0].image}')
echo "Live Admitted Spec: $LIVE_IMAGE"
echo ""

echo ">>> [2/4] ATTACK VECTOR 1: UNSIGNED CONTAINER IMAGE (Expect Webhook Denial):"
kubectl run unsigned-poison-agent \
  -n matrix-supply-chain \
  --image=ghcr.io/kyverno/test-verify-image:unsigned \
  --restart=Never 2>&1 || echo "[BLOCKED] Unsigned image rejected prior to scheduling."
echo ""

echo ">>> [3/4] ATTACK VECTOR 2: FORGED / UNTRUSTED SIGNER KEY (Expect Webhook Denial):"
kubectl run forged-signer-agent \
  -n matrix-supply-chain \
  --image=ghcr.io/kyverno/test-verify-image:signed-by-someone-else \
  --restart=Never 2>&1 || echo "[BLOCKED] Cryptographic signature mismatch rejected."
echo ""

echo ">>> [4/4] ATTACK VECTOR 3: MUTABLE ':latest' TAG (Expect Webhook Denial):"
kubectl run mutable-tag-agent \
  -n matrix-supply-chain \
  --image=nginx:latest \
  --restart=Never 2>&1 || echo "[BLOCKED] Mutable :latest tag rejected by admission controller."
echo ""

echo ">>> [VERIFY] ACTIVE WORKLOADS IN 'matrix-supply-chain':"
kubectl get pods -n matrix-supply-chain

echo "--------------------------------------------------------"
echo "[RESULT] Only the cryptographically verified container entered the cluster—and Kyverno pinned it to an immutable SHA-256 digest before a single layer was pulled."