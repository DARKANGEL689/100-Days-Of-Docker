#!/bin/bash
echo "[DEPLOY] Provisioning Temporal Durable Execution Core (gRPC + SQLite + Web UI)..."
kubectl apply -f 1-temporal-core.yaml

echo "[WAIT] Aligning Temporal Core..."
kubectl wait --for=condition=available deployment/temporal-core --timeout=90s

echo "[DEPLOY] Launching Durable AI Agent Worker..."
kubectl apply -f 2-durable-agent-worker.yaml

echo "[WAIT] Installing Temporal Python SDK & Arming Task Queue (25s)..."
kubectl wait --for=condition=available deployment/durable-agent-worker --timeout=120s

echo "Durable Execution Matrix is ARMED. Agents can now survive catastrophic pod termination."