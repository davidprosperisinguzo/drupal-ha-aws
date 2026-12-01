#!/usr/bin/env bash
set -euo pipefail

bootstrap_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
repo="$(terraform -chdir="$bootstrap_dir" output -raw github_repository)"
region="$(terraform -chdir="$bootstrap_dir" output -raw aws_region)"
state_bucket="$(terraform -chdir="$bootstrap_dir" output -raw state_bucket_name)"
transfer_bucket="$(terraform -chdir="$bootstrap_dir" output -raw ansible_transfer_bucket_name)"
role_arn="$(terraform -chdir="$bootstrap_dir" output -raw github_terraform_role_arn)"
admin_username="$(terraform -chdir="$bootstrap_dir" output -raw drupal_admin_username)"

gh auth status >/dev/null
actual_repo="$(gh repo view "$repo" --json nameWithOwner --jq .nameWithOwner)"
if [[ "$actual_repo" != "$repo" ]]; then
  printf 'GitHub repository mismatch: expected %s, received %s\n' "$repo" "$actual_repo" >&2
  exit 1
fi

gh api --method PUT "repos/${repo}/environments/production" \
  -F 'deployment_branch_policy[protected_branches]=false' \
  -F 'deployment_branch_policy[custom_branch_policies]=true' >/dev/null

existing_branches="$(gh api "repos/${repo}/environments/production/deployment-branch-policies" --jq '.branch_policies[].name')"
if ! grep -Fxq "main" <<<"$existing_branches"; then
  gh api --method POST "repos/${repo}/environments/production/deployment-branch-policies" \
    -f name=main >/dev/null
fi

gh variable set AWS_REGION --repo "$repo" --body "$region"
gh variable set TF_STATE_BUCKET --repo "$repo" --body "$state_bucket"
gh variable set ANSIBLE_TRANSFER_BUCKET_NAME --repo "$repo" --body "$transfer_bucket"
gh variable set AWS_TERRAFORM_ROLE_ARN --repo "$repo" --body "$role_arn"
gh variable set DRUPAL_ADMIN_USERNAME --repo "$repo" --body "$admin_username"

set_github_secret() {
  local name="$1"
  local prompt="$2"
  local minimum_length="$3"
  local secret_value

  while true; do
    read -r -s -p "$prompt: " secret_value
    printf '\n'
    if [[ -n "$secret_value" && "${#secret_value}" -ge "$minimum_length" ]]; then
      break
    fi
    printf 'Value must be non-empty and at least %s characters.\n' "$minimum_length" >&2
  done

  printf '%s' "$secret_value" | gh secret set "$name" --repo "$repo"
  unset secret_value
}

read -r -p "Drupal administrator email: " admin_email
if [[ -z "$admin_email" ]]; then
  printf 'Drupal administrator email cannot be empty.\n' >&2
  exit 1
fi
printf '%s' "$admin_email" | gh secret set DRUPAL_ADMIN_EMAIL --repo "$repo"
unset admin_email

set_github_secret DRUPAL_ADMIN_PASSWORD "Drupal administrator password (hidden)" 8
set_github_secret DRUPAL_HASH_SALT "Drupal hash salt (hidden)" 32
set_github_secret GRAFANA_ADMIN_PASSWORD "Grafana administrator password (hidden)" 8

printf 'GitHub production environment, variables, and secrets are configured for %s.\n' "$repo"
