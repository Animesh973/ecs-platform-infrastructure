#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 dev|prod|all" >&2
  exit 2
fi

target="$1"
case "$target" in
  dev|prod|all) ;;
  *)
    echo "Target must be dev, prod, or all." >&2
    exit 2
    ;;
esac

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

region_from_config="$(awk -F '"' '/^[[:space:]]*aws_region[[:space:]]*=/{print $2; exit}' environments/shared.tfvars)"
export AWS_REGION="${AWS_REGION:-$region_from_config}"
if [[ -z "$AWS_REGION" ]]; then
  echo "Set AWS_REGION or define aws_region in environments/shared.tfvars." >&2
  exit 1
fi

account_id="$(aws sts get-caller-identity --query Account --output text)"
if [[ ! "$account_id" =~ ^[0-9]{12}$ ]]; then
  echo "Could not determine the 12-digit AWS account ID." >&2
  exit 1
fi

plan_dir="$(mktemp -d)"
trap 'rm -rf -- "$plan_dir"' EXIT

case "$target" in
  dev) confirmation="DELETE DEV $account_id" ;;
  prod) confirmation="DELETE PROD $account_id" ;;
  all) confirmation="DELETE ALL $account_id" ;;
esac

echo "AWS account: $account_id"
echo "AWS region:  $AWS_REGION"
echo "Destroy target: $target"
if [[ "$target" == "all" ]]; then
  echo "WARNING: this removes DEV, PROD, shared infrastructure, ECR images, and EFS uploaded PDFs."
  echo "The S3 Terraform state bucket is retained."
fi

plan_environment() {
  local environment="$1"
  local terraform_dir="environments/$environment"
  local plan_path="$plan_dir/$environment.tfplan"

  terraform -chdir="$terraform_dir" init -input=false
  terraform -chdir="$terraform_dir" validate
  terraform -chdir="$terraform_dir" plan \
    -destroy -input=false -no-color \
    -var-file="../$environment.tfvars" \
    -out="$plan_path"
  terraform -chdir="$terraform_dir" show -no-color "$plan_path"
}

if [[ "$target" == "dev" || "$target" == "all" ]]; then
  plan_environment "dev"
fi

if [[ "$target" == "prod" || "$target" == "all" ]]; then
  plan_environment "prod"
fi

if [[ "$target" == "all" ]]; then
  terraform init -input=false
  terraform validate
  terraform plan \
    -destroy -input=false -no-color \
    -var-file="environments/shared.tfvars" \
    -var="force_delete_ecr_images=true" \
    -out="$plan_dir/shared.tfplan"
  terraform show -no-color "$plan_dir/shared.tfplan"
fi

read -r -p "Type '$confirmation' to apply the destroy plan: " typed_confirmation
if [[ "$typed_confirmation" != "$confirmation" ]]; then
  echo "Confirmation did not match; no resources were destroyed." >&2
  exit 1
fi

apply_environment() {
  local environment="$1"
  terraform -chdir="environments/$environment" apply -input=false "$plan_dir/$environment.tfplan"
}

if [[ "$target" == "dev" ]]; then
  apply_environment "dev"
elif [[ "$target" == "prod" ]]; then
  apply_environment "prod"
else
  apply_environment "dev"
  apply_environment "prod"
  terraform apply -input=false "$plan_dir/shared.tfplan"
fi
