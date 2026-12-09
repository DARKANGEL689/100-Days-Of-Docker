#!/bin/bash
echo "Executing clean teardown of Day 219 Architecture..."
kubectl delete -f 2-durable-agent-worker.yaml --ignore-not-found
kubectl delete -f 1-temporal-core.yaml --ignore-not-found
echo "Teardown complete. Temporal core and durable agent workers flushed."