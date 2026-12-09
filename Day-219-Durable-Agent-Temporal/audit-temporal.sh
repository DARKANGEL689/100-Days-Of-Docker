#!/bin/bash
echo "Auditing Crash-Proof Durable AI Agent Execution (Temporal)..."
echo "--------------------------------------------------------"

WF_ID="incident-matrix-$(date +%s)"
POD_A=$(kubectl get pods -l app=durable-agent-worker -o jsonpath='{.items[0].metadata.name}')
echo "[INIT] Original Worker Pod: $POD_A"
echo "[INIT] Workflow ID: $WF_ID"
echo ""

echo ">>> [1/5] STARTING MULTI-STEP AI AGENT WORKFLOW:"
kubectl exec -i $POD_A -- sh -c "PYTHONPATH=/workspace python /workspace/client.py start $WF_ID vllm-inference-gateway"
sleep 5
echo ""

echo ">>> [2/5] QUERYING LIVE STATE (EXPECT DURABLE PAUSE AT REQUIRE_HUMAN):"
kubectl exec -i $POD_A -- sh -c "PYTHONPATH=/workspace python /workspace/client.py status $WF_ID"
echo ""

echo ">>> [3/5] CATASTROPHIC SABOTAGE: ASSASSINATING WORKER POD MID-FLIGHT..."
kubectl delete pod $POD_A --force --grace-period=0
echo "Waiting for Kubernetes ReplicaSet to boot a brand-new replacement worker pod..."
sleep 5
kubectl wait --for=condition=available deployment/durable-agent-worker --timeout=120s
POD_B=$(kubectl get pods -l app=durable-agent-worker -o jsonpath='{.items[0].metadata.name}')
echo "[RECOVERY] New Replacement Worker Pod: $POD_B"
echo ""

echo ">>> [4/5] SENDING ASYNCHRONOUS HUMAN APPROVAL SIGNAL TO SURVIVING WORKFLOW:"
kubectl exec -i $POD_B -- sh -c "PYTHONPATH=/workspace python /workspace/client.py approve $WF_ID Ahad-DARKANGEL689"
sleep 3
echo ""

echo ">>> [5/5] EXTRACTING FINAL DETERMINISTIC RESULT & NEW WORKER LOGS:"
kubectl exec -i $POD_B -- sh -c "PYTHONPATH=/workspace python /workspace/client.py result $WF_ID"
echo ""
echo "--- Logs from Replacement Pod ($POD_B) ---"
kubectl logs $POD_B

echo "--------------------------------------------------------"
echo "[RESULT] Notice two things: 'analyzed_by' belongs to the dead pod ($POD_A) and NEVER re-ran, while 'executed_by' ran cleanly on the fresh pod ($POD_B) after receiving the async approval signal."
echo "[BONUS] Inspect the full immutable Event History UI anytime via: kubectl port-forward svc/temporal-core-svc 8233:8233 -> http://localhost:8233"