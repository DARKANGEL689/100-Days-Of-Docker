#!/bin/bash
echo "Executing clean teardown of Day 220 Architecture..."
kubectl delete -f 2-wasm-sandbox-engine.yaml --ignore-not-found
kubectl delete -f 1-sandbox-network-policy.yaml --ignore-not-found
echo "Teardown complete. WebAssembly sandbox and zero-egress network policies removed."