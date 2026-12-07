#!/bin/bash
echo "Executing clean teardown of Day 218 Architecture..."
kubectl delete -f 2-transit-eaas-job.yaml --ignore-not-found
kubectl delete -f 1-vault-agent-workload.yaml --ignore-not-found
helm uninstall vault -n vault-system 2>/dev/null || true
kubectl delete namespace vault-system --ignore-not-found
echo "Teardown complete. Vault server, sidecar injector, and transient keys purged."