#!/usr/bin/env bash
set -euo pipefail

bootstrap_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
provider_address="aws_iam_openid_connect_provider.github"

for command_name in terraform aws gh; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    printf 'Required command not found: %s\n' "$command_name" >&2
    exit 1
  fi
done

aws sts get-caller-identity >/dev/null
gh auth status >/dev/null

terraform -chdir="$bootstrap_dir" init -input=false

github_repository="$(printf 'var.github_repository\n' | terraform -chdir="$bootstrap_dir" console -no-color | tr -d '"')"
github_ids="$(gh api "repos/${github_repository}" --jq '[.owner.id, .id] | @tsv')"
IFS=$'\t' read -r github_owner_id github_repository_id <<<"$github_ids"
if [[ ! "$github_owner_id" =~ ^[0-9]+$ || ! "$github_repository_id" =~ ^[0-9]+$ ]]; then
  printf 'Could not resolve numeric GitHub owner/repository IDs for %s.\n' "$github_repository" >&2
  exit 1
fi
export TF_VAR_github_owner_id="$github_owner_id"
export TF_VAR_github_repository_id="$github_repository_id"

account_id="$(aws sts get-caller-identity --query Account --output text)"
provider_arn="arn:aws:iam::${account_id}:oidc-provider/token.actions.githubusercontent.com"
if provider_response="$(aws iam get-open-id-connect-provider \
  --open-id-connect-provider-arn "$provider_arn" 2>&1)"; then
  state_resources="$(terraform -chdir="$bootstrap_dir" state list)"
  if ! grep -Fxq "$provider_address" <<<"$state_resources"; then
    terraform -chdir="$bootstrap_dir" import -input=false "$provider_address" "$provider_arn"
  fi
elif ! grep -q "NoSuchEntity" <<<"$provider_response"; then
  printf '%s\n' "$provider_response" >&2
  exit 1
fi

plan_file="$(mktemp "${TMPDIR:-/tmp}/drupal-ha-bootstrap.XXXXXX.tfplan")"
trap 'rm -f "$plan_file"' EXIT

terraform -chdir="$bootstrap_dir" plan -input=false -out="$plan_file"
terraform -chdir="$bootstrap_dir" show "$plan_file"
read -r -p "Apply only the state-bucket and GitHub OIDC/IAM bootstrap plan? [y/N] " confirmation
if [[ "$confirmation" != "y" && "$confirmation" != "Y" ]]; then
  printf 'Bootstrap was not applied.\n'
  exit 1
fi
terraform -chdir="$bootstrap_dir" apply -input=false "$plan_file"

bash "$bootstrap_dir/configure-github.sh"
