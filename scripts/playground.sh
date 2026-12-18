#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/../environments/aws/playground"
export AWS_PROFILE="${AWS_PROFILE:-personal}"
export AWS_REGION=us-east-1
export TF_WORKSPACE=default
export TF_DATA_DIR="$PWD/.terraform"
# Keep the normal confirmation and locking behavior for lifecycle commands.
unset TF_CLI_ARGS TF_CLI_ARGS_init TF_CLI_ARGS_apply TF_CLI_ARGS_destroy TF_CLI_ARGS_plan
account=424440124781
bucket="playground-terraform-state-$account"
key=environments/playground/terraform.tfstate

case "${1:-}" in
  init|check|plan|up|status|down|verify-up|verify-down) ;;
  *) echo "Use make help for available targets." >&2; exit 2 ;;
esac
for cmd in aws terraform jq; do
  command -v "$cmd" >/dev/null || { echo "Missing command: $cmd" >&2; exit 1; }
done
test -s backend.tf || { echo "Playground backend missing." >&2; exit 1; }
actual=$(aws sts get-caller-identity --query Account --output text)
if [[ "$actual" != "$account" ]]; then
  echo "Refusing AWS account $actual. Expected $account." >&2
  exit 1
fi

terraform init -input=false
# Check the effective backend before allowing any operation on infrastructure.
if ! jq -e --arg b "$bucket" --arg k "$key" --arg r "$AWS_REGION" '
  .backend | .type == "s3" and
  (.config | .bucket == $b and .key == $k and .region == $r
    and .use_lockfile == true and .encrypt == true)
' "$TF_DATA_DIR/terraform.tfstate" >/dev/null; then
  echo "Unexpected playground backend. Stopping." >&2
  exit 1
fi
echo "AWS $account | $AWS_REGION | s3://$bucket/$key"
case "$1" in
  init) exit 0 ;;
  verify-up|verify-down) source ../../../scripts/verify-network.sh ;;
  status)
    objects=$(aws s3api list-objects-v2 --bucket "$bucket" --prefix "$key" \
      --expected-bucket-owner "$account" --output json)
    if jq -e --arg k "$key" 'any(.Contents[]?; .Key == $k)' <<< "$objects" >/dev/null; then
      terraform state list
    else
      echo "No playground state object yet."
    fi
    exit 0 ;;
  check)
    terraform fmt -check -recursive -diff
    terraform fmt -check -recursive -diff ../../../modules/aws/networking
    terraform validate ;;
  plan) terraform plan -lock-timeout=60s ;;
  up) terraform apply -lock-timeout=60s ;;
  down) terraform destroy -lock-timeout=60s ;;
esac
