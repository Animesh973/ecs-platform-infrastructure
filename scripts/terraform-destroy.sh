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

if [[ "$target" == "dev" ]]; then
  other_environment="prod"
else
  other_environment="dev"
fi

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

echo "AWS account: $account_id"
echo "AWS region:  $AWS_REGION"
echo "Destroy target: $target"
echo "The S3 Terraform state bucket is retained."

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

plan_environment "$target"

other_terraform_dir="environments/$other_environment"
terraform -chdir="$other_terraform_dir" init -input=false
if other_resources="$(terraform -chdir="$other_terraform_dir" state list 2>&1)"; then
  :
elif grep -Fq "No state file was found!" <<< "$other_resources"; then
  echo "$other_environment has no Terraform state file; treating it as empty."
  other_resources=""
else
  printf '%s\n' "$other_resources" >&2
  exit 1
fi
destroy_shared=false

if [[ -z "$other_resources" ]]; then
  destroy_shared=true
  echo "No managed resources remain in $other_environment; shared resources will also be destroyed."
  echo "WARNING: this includes the VPC, ECR images, EFS filesystem, and uploaded PDFs."
  terraform init -input=false
  terraform validate
  terraform plan \
    -destroy -input=false -no-color \
    -var-file="environments/shared.tfvars" \
    -var="force_delete_ecr_images=true" \
    -out="$plan_dir/shared.tfplan"
  terraform show -no-color "$plan_dir/shared.tfplan"
else
  echo "$other_environment still has Terraform-managed resources; shared resources will be retained."
fi

target_label="$(printf '%s' "$target" | tr '[:lower:]' '[:upper:]')"
if [[ "$destroy_shared" == "true" ]]; then
  confirmation="DELETE $target_label AND SHARED $account_id"
else
  confirmation="DELETE $target_label $account_id"
fi

read -r -p "Type '$confirmation' to apply the destroy plan: " typed_confirmation
if [[ "$typed_confirmation" != "$confirmation" ]]; then
  echo "Confirmation did not match; no resources were destroyed." >&2
  exit 1
fi

terraform -chdir="environments/$target" apply -input=false "$plan_dir/$target.tfplan"
if [[ "$destroy_shared" == "true" ]]; then
  project_name="$(awk -F '"' '/^[[:space:]]*project_name[[:space:]]*=/{print $2; exit}' environments/shared.tfvars)"
  if [[ -z "$project_name" ]]; then
    echo "Could not read project_name from environments/shared.tfvars." >&2
    exit 1
  fi

  for service in frontend backend; do
    repository_name="${project_name}-${service}"
    if repository_description="$(aws ecr describe-repositories --repository-names "$repository_name" --output json 2>&1)"; then
      aws ecr delete-repository --repository-name "$repository_name" --force
    elif grep -Fq "RepositoryNotFoundException" <<< "$repository_description"; then
      echo "ECR repository $repository_name is already absent."
    else
      printf '%s\n' "$repository_description" >&2
      exit 1
    fi
  done

  terraform apply -input=false "$plan_dir/shared.tfplan"
fi
