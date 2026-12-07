## Day 218: Dynamic Secrets & Encryption-as-a-Service (HashiCorp Vault)

**Objective:** Eliminate static Kubernetes `Secret` objects in etcd and prevent raw encryption key exposure inside container memory by engineering a HashiCorp Vault control plane with Mutating Sidecar RAM Injection and AES-256-GCM Transit Encryption-as-a-Service.

### Architecture & Engineering Logs
1. **Control Plane & Webhook Provisioning:** Deployed HashiCorp Vault and the `vault-agent-injector` mutating admission webhook into `vault-system` via Helm, binding Kubernetes TokenReview authentication to a least-privilege HCL policy (`ai-agent-policy`) scoped exclusively to `vault-attested-agent`.
2. **In-Memory Sidecar Injection & Zero-Downtime Rotation:** Annotated the target AI deployment to dynamically render `matrix-kv/data/agents/llm-gateway` into an ephemeral `tmpfs` mount (`/vault/secrets/ai-credentials.json`) with a 5-second refresh cadence, enabling live credential rotation with zero pod restarts.
3. **Transit Encryption-as-a-Service & Rogue Audit:** Provisioned an `aes256-gcm96` keyring (`matrix-memory-key`) inside Vault's Transit engine. Validated pure-Python ServiceAccount JWT login and remote encrypt/decrypt round-trips without the raw key ever entering the client pod, while confirming HTTP 400/403 rejection against an unbound `default` ServiceAccount harvester pod.