#!/usr/bin/env bash
set +x
set -euo pipefail
umask 077
export AWS_REGION=us-east-1 AWS_PAGER=""
fail() { echo "$*" >&2; exit 1; }
for tool in aws kubectl flux jq ssh-keygen; do
  command -v "$tool" >/dev/null || fail "Missing command: $tool"
done
account=424440124781
[[ "$CLUSTER_NAME" == playground && "$CLUSTER_ENDPOINT" == https://* ]] || fail "Unexpected EKS target"
[[ "$FLUX_SECRET_ARN" == arn:aws:secretsmanager:us-east-1:"$account":secret:* ]] || fail "Wrong secret account or region"
[[ "$(aws sts get-caller-identity --query Account --output text)" == "$account" ]] || fail "Wrong AWS account"

tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
export KUBECONFIG="$tmp/config"
aws eks update-kubeconfig --region "$AWS_REGION" --name "$CLUSTER_NAME" \
  --alias playground --kubeconfig "$KUBECONFIG" >/dev/null
k() { kubectl --kubeconfig "$KUBECONFIG" --context playground "$@"; }
f() { flux --kubeconfig "$KUBECONFIG" --context playground "$@"; }
[[ "$(k config view --minify -o 'jsonpath={.clusters[0].cluster.server}')" == "$CLUSTER_ENDPOINT" ]] ||
  fail "Kubeconfig endpoint does not match the Terraform cluster"
k wait --for=condition=Ready node --all --timeout=5m
f check --pre
f install --timeout=5m
f check
k apply -f access.yaml

# The key is never an argument, a Terraform value or a file on the runner.
# Keep kubectl error output from echoing a rejected Secret into Terraform logs.
(
  unset deploy_key
  deploy_key=$(aws secretsmanager get-secret-value --secret-id "$FLUX_SECRET_ARN" \
    --version-stage AWSCURRENT --output json |
    jq -er '.SecretString | select(type == "string" and length > 0)') ||
    fail "Could not read AWSCURRENT as a raw SecretString"
  printf '%s\n' "$deploy_key" | ssh-keygen -y -P '' -f /dev/stdin >/dev/null 2>&1 ||
    fail "Expected an unencrypted SSH private key in raw multiline format"
  printf '%s\n' "$deploy_key" | jq -Rs --rawfile hosts github.known_hosts '
    {apiVersion:"v1",kind:"Secret",metadata:{name:"playground-ssh",namespace:"flux-system"},
     type:"Opaque",data:{identity:(. | @base64),known_hosts:($hosts | @base64)}}' |
    k apply --server-side --field-manager=playground-cli -f - >/dev/null 2>&1 ||
    fail "Could not apply flux-system/playground-ssh. Check Kubernetes Secret permissions."
)

k apply -f sync.yaml
f reconcile kustomization playground -n flux-system --with-source --timeout=5m
f get sources git -n flux-system
f get kustomizations -n flux-system
