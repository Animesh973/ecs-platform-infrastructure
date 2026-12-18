#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
  echo "Usage: $0 dev|prod" >&2
  exit 2
fi

target="$1"
case "$target" in
  dev|prod) ;;
  *)
    echo "Target must be dev or prod." >&2
    exit 2
    ;;
esac

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"

environment_config="environments/$target.tfvars"
region_from_config="$(awk -F '"' '/^[[:space:]]*aws_region[[:space:]]*=/{print $2; exit}' "$environment_config")"
export AWS_REGION="${AWS_REGION:-$region_from_config}"
if [[ -z "$AWS_REGION" ]]; then
  echo "Set AWS_REGION or define aws_region in $environment_config." >&2
  exit 1
fi
if [[ -z "${TF_VAR_alert_email:-}" ]]; then
  echo "Set TF_VAR_alert_email to the alert subscription address used by this environment." >&2
  exit 1
fi

account_id="$(aws sts get-caller-identity --query Account --output text)"
if [[ ! "$account_id" =~ ^[0-9]{12}$ ]]; then
  echo "Could not determine the 12-digit AWS account ID." >&2
  exit 1
fi

plan_dir="$(mktemp -d)"
trap 'rm -rf -- "$plan_dir"' EXIT

echo "AWS account: $account_id"
echo "AWS region:  $AWS_REGION"
echo "Destroy target: $target"
echo "WARNING: this removes the environment VPC, ECR images, EFS filesystem, and uploaded PDFs."
echo "The S3 Terraform state bucket is retained."

terraform_dir="environments/$target"
terraform -chdir="$terraform_dir" init -input=false
terraform -chdir="$terraform_dir" validate
terraform -chdir="$terraform_dir" plan \
  -destroy -input=false -no-color \
  -var-file="../$target.tfvars" \
  -out="$plan_dir/$target.tfplan"
terraform -chdir="$terraform_dir" show -no-color "$plan_dir/$target.tfplan"

target_label="$(printf '%s' "$target" | tr '[:lower:]' '[:upper:]')"
confirmation="DELETE $target_label $account_id"
read -r -p "Type '$confirmation' to apply the destroy plan: " typed_confirmation
if [[ "$typed_confirmation" != "$confirmation" ]]; then
  echo "Confirmation did not match; no resources were destroyed." >&2
  exit 1
fi

project_name="$(awk -F '"' '/^[[:space:]]*project_name[[:space:]]*=/{print $2; exit}' "$environment_config")"
if [[ -z "$project_name" ]]; then
  echo "Could not read project_name from $environment_config." >&2
  exit 1
fi

for service in frontend backend; do
  repository_name="${project_name}-${target}-${service}"
  if repository_description="$(aws ecr describe-repositories --repository-names "$repository_name" --output json 2>&1)"; then
    aws ecr delete-repository --repository-name "$repository_name" --force
  elif grep -Fq "RepositoryNotFoundException" <<< "$repository_description"; then
    echo "ECR repository $repository_name is already absent."
  else
    printf '%s\n' "$repository_description" >&2
    exit 1
  fi
done

terraform -chdir="$terraform_dir" apply -input=false "$plan_dir/$target.tfplan"
