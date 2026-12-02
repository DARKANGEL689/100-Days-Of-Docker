#!/bin/bash
echo "Executing clean teardown of Day 216 Architecture..."
kubectl delete -f 2-pep-enforcement-gateway.yaml --ignore-not-found
kubectl delete -f 1-opa-rego-policy.yaml --ignore-not-found
echo "Teardown complete. OPA policy engine and PEP gateway collapsed."