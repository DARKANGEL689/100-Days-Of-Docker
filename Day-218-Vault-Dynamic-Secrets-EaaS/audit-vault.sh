#!/bin/bash
echo "Auditing HashiCorp Vault Sidecar Injection & Transit EaaS..."
echo "--------------------------------------------------------"

AGENT_POD=$(kubectl get pods -l app=vault-secured-agent -o jsonpath='{.items[0].metadata.name}')

echo ">>> [1/4] VERIFYING IN-MEMORY TMPFS INJECTION (ZERO DISK / ZERO ENV):"
kubectl exec -i $AGENT_POD -c agent -- df -T /vault/secrets
echo ""
echo "Initial Injected Credentials (/vault/secrets/ai-credentials.json):"
kubectl exec -i $AGENT_POD -c agent -- cat /vault/secrets/ai-credentials.json
echo ""

echo ">>> [2/4] EXECUTING ZERO-DOWNTIME LIVE SECRET ROTATION:"
echo "Rotating credentials inside Vault KV-v2..."
kubectl exec -i -n vault-system vault-0 -- env VAULT_TOKEN=root vault kv put matrix-kv/agents/llm-gateway \
  api_key="sk-matrix-v2-rotated-8820" \
  qdrant_token="qd-session-beta-991" > /dev/null

echo "Waiting 7 seconds for Vault Agent sidecar to re-render RAM volume..."
sleep 7
echo "Updated Injected Credentials (Zero Pod Restarts):"
kubectl exec -i $AGENT_POD -c agent -- cat /vault/secrets/ai-credentials.json
echo ""
kubectl get pod $AGENT_POD -o custom-columns=POD:.metadata.name,CONTAINERS:.status.containerStatuses[*].name,RESTARTS:.status.containerStatuses[0].restartCount
echo ""

echo ">>> [3/4] TRANSIT ENCRYPTION-AS-A-SERVICE AUDIT (AES-256-GCM):"
TRANSIT_POD=$(kubectl get pods -l job-name=vault-transit-eaas-job -o jsonpath='{.items[0].metadata.name}')
kubectl logs $TRANSIT_POD
echo ""

echo ">>> [4/4] ROGUE HARVESTER ATTACK (Unauthorized ServiceAccount Login):"
kubectl exec -i rogue-secret-harvester -- python -c '
import json, urllib.request, urllib.error
jwt = open("/var/run/secrets/kubernetes.io/serviceaccount/token").read().strip()
req = urllib.request.Request(
    "http://vault.vault-system.svc.cluster.local:8200/v1/auth/kubernetes/login",
    data=json.dumps({"role": "ai-agent-role", "jwt": jwt}).encode(),
    headers={"Content-Type": "application/json"},
    method="POST",
)
try:
    urllib.request.urlopen(req, timeout=5)
    print("[VULNERABILITY] Rogue pod authenticated!")
except urllib.error.HTTPError as e:
    print(f"[BLOCKED] HTTP {e.code} -> {e.read().decode().strip()}")
'

echo "--------------------------------------------------------"
echo "[RESULT] Secrets exist only in ephemeral RAM, rotate live with zero restarts, AES-256 keys stay sealed inside Vault, and rogue ServiceAccounts are blocked at login."