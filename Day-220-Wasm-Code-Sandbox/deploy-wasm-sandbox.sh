#!/bin/bash
echo "[DEPLOY] Enforcing Zero-Egress NetworkPolicy for Sandbox Perimeter..."
kubectl apply -f 1-sandbox-network-policy.yaml

echo "[DEPLOY] Provisioning Hardened Wasmtime Sandbox Engine (Init Bootstrap -> Read-Only Runtime)..."
kubectl apply -f 2-wasm-sandbox-engine.yaml

echo "[WAIT] Installing Wasmtime JIT Runtime & Arming Non-Root Sandbox Pod..."
kubectl wait --for=condition=available deployment/wasm-code-sandbox --timeout=120s

echo "Zero-Trust WebAssembly Sandbox Matrix is ARMED. Untrusted AI code is isolated in linear memory."