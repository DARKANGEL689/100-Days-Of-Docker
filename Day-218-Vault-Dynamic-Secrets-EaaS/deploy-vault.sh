#!/bin/bash
echo "[INIT] Adding Official HashiCorp Helm Repository..."
helm repo add hashicorp https://helm.releases.hashicorp.com
helm repo update

echo "[DEPLOY] Provisioning HashiCorp Vault Server & Sidecar Injector Webhook..."
helm upgrade --install vault hashicorp/vault \
  --namespace vault-system \
  --create-namespace \
  --set "server.dev.enabled=true" \
  --set "server.dev.devRootToken=root" \
  --set "injector.enabled=true" \
  --wait

echo "[WAIT] Aligning Vault Control Plane & Admission Webhook..."
kubectl wait --for=condition=ready pod/vault-0 -n vault-system --timeout=120s
kubectl wait --for=condition=ready pod -l app.kubernetes.io/name=vault-agent-injector -n vault-system --timeout=120s

echo "[CONFIG] Enabling Kubernetes Auth, KV-v2 Secrets, and Transit AES-256-GCM Engine..."
kubectl exec -i -n vault-system vault-0 -- env VAULT_TOKEN=root sh -c '
  vault auth enable kubernetes || true
  vault write auth/kubernetes/config kubernetes_host="https://$KUBERNETES_PORT_443_TCP_ADDR:443"

  vault secrets enable -path=matrix-kv kv-v2 || true
  vault kv put matrix-kv/agents/llm-gateway \
    api_key="sk-matrix-v1-initial-9941" \
    qdrant_token="qd-session-alpha-772"

  vault secrets enable transit || true
  vault write -f transit/keys/matrix-memory-key type=aes256-gcm96

  vault policy write ai-agent-policy - <<EOF
path "matrix-kv/data/agents/llm-gateway" {
  capabilities = ["read"]
}
path "transit/encrypt/matrix-memory-key" {
  capabilities = ["update"]
}
path "transit/decrypt/matrix-memory-key" {
  capabilities = ["update"]
}
EOF

  vault write auth/kubernetes/role/ai-agent-role \
    bound_service_account_names=vault-attested-agent \
    bound_service_account_namespaces=default \
    policies=ai-agent-policy \
    ttl=15m
'

echo "[DEPLOY] Launching RAM-Injected AI Agent & Rogue Harvester..."
kubectl apply -f 1-vault-agent-workload.yaml
kubectl wait --for=condition=available deployment/vault-secured-agent --timeout=90s
kubectl wait --for=condition=ready pod/rogue-secret-harvester --timeout=90s

echo "[DEPLOY] Executing Vault Transit Encryption-as-a-Service Job..."
kubectl apply -f 2-transit-eaas-job.yaml
kubectl wait --for=condition=complete job/vault-transit-eaas-job --timeout=90s

echo "Vault Dynamic Secrets & EaaS Matrix is ARMED. Zero Kubernetes Secrets stored in etcd."