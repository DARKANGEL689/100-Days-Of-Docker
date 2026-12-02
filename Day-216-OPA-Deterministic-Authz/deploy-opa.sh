#!/bin/bash
echo "[DEPLOY] Provisioning Open Policy Agent (OPA) PDP & Rego v1 Policies..."
kubectl apply -f 1-opa-rego-policy.yaml

echo "[WAIT] Aligning OPA Policy Engine..."
kubectl wait --for=condition=available deployment/opa-policy-engine --timeout=90s

echo "[DEPLOY] Provisioning MCP Policy Enforcement Point (PEP) & Evidence Ledger..."
kubectl apply -f 2-pep-enforcement-gateway.yaml

echo "[WAIT] Installing FastAPI Runtime & Binding PEP to OPA PDP (20s)..."
sleep 20
kubectl wait --for=condition=available deployment/mcp-policy-gateway --timeout=90s

echo "Deterministic Authorization Matrix is ARMED. Every MCP tool call now passes through OPA."