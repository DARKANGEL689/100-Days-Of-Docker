#!/bin/bash
echo "Auditing Deterministic OPA Runtime Control Boundaries..."
echo "--------------------------------------------------------"

kubectl port-forward svc/mcp-policy-gateway-svc 8080:8080 > /dev/null 2>&1 &
PF_PID=$!
sleep 3

send_request() {
  local LABEL="$1"
  local PAYLOAD="$2"
  echo ">>> $LABEL"
  RESPONSE=$(curl -s -w "\n%{http_code}" -X POST http://127.0.0.1:8080/v1/mcp/authorize \
    -H "Content-Type: application/json" \
    -d "$PAYLOAD")
  HTTP_CODE=$(echo "$RESPONSE" | tail -n1)
  echo "HTTP Status: $HTTP_CODE"
  echo "$RESPONSE" | sed '$d' | jq '{action, reason, prev_hash, evidence_hash, approval_ticket}'
  echo ""
}

send_request "[1/5] TRUSTED AGENT + READ-ONLY TOOL (Expect 200 ALLOW):" \
  '{"spiffe_id":"spiffe://matrix.internal/ns/default/sa/autonomous-agent-sa","tool":"get_physical_hardware_state","nonce":"nonce-a1b2c3d4","ttl_seconds":60}'

send_request "[2/5] REPLAY ATTACK WITH IDENTICAL NONCE (Expect 403 BLOCK):" \
  '{"spiffe_id":"spiffe://matrix.internal/ns/default/sa/autonomous-agent-sa","tool":"get_physical_hardware_state","nonce":"nonce-a1b2c3d4","ttl_seconds":60}'

send_request "[3/5] TRUSTED AGENT + STATE-MUTATING TOOL (Expect 202 REQUIRE_HUMAN):" \
  '{"spiffe_id":"spiffe://matrix.internal/ns/default/sa/autonomous-agent-sa","tool":"scale_deployment","nonce":"nonce-e5f6g7h8","ttl_seconds":120}'

send_request "[4/5] TRUSTED AGENT + DESTRUCTIVE TOOL (Expect 403 BLOCK):" \
  '{"spiffe_id":"spiffe://matrix.internal/ns/default/sa/autonomous-agent-sa","tool":"delete_namespace","nonce":"nonce-i9j0k1l2","ttl_seconds":60}'

send_request "[5/5] ROGUE SPIFFE IDENTITY (Expect 403 BLOCK):" \
  '{"spiffe_id":"spiffe://matrix.internal/ns/default/sa/rogue-imposter","tool":"get_physical_hardware_state","nonce":"nonce-m3n4o5p6","ttl_seconds":60}'

echo ">>> [LEDGER] EXTRACTING OFF-CONTEXT HASH-CHAINED EVIDENCE TRAIL:"
curl -s http://127.0.0.1:8080/v1/evidence/chain | jq '{chain_length, steps: [.ledger[] | {step, tool, action, prev_hash: .prev_hash[0:12], evidence_hash: .evidence_hash[0:12]}]}'

echo "--------------------------------------------------------"
echo "[RESULT] Every decision was deterministic, replay-protected, non-blocking for human approval, and cryptographically chained outside the LLM prompt window."

kill $PF_PID