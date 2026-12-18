# Veridox Terraform ownership and deployment

The root Terraform configuration owns shared resources only: the VPC and subnets,
security groups, SSM endpoints, ECR repositories, EFS/access points, Golden AMI
builder, patch management, and alert topic. Its existing S3 state key remains
`ecs-platform/terraform.tfstate`.

The `environments/dev` and `environments/prod` roots each own only that
environment's ALB, app IAM role, launch template/ASG, scaling policies,
deployment parameters, and monitoring. Their state keys are
`ecs-platform/dev.tfstate` and `ecs-platform/prod.tfstate`; each reads shared
outputs through `terraform_remote_state`. Do not run both environment configs
against the same key or put environment resources back into the shared root.

The legacy shared state was empty when inspected, so no Terraform state move is
currently required. If a non-empty state is discovered before the first apply,
stop and inventory it before applying: keep shared resource addresses in the
shared state and move each environment's existing `module.alb`,
`module.iam`, `module.ec2_asg`, `module.autoscaling`, and
`module.monitoring` instances into that environment's state with
`terraform state mv` between backed-up state files. Verify the source and
destination `terraform state list` results and plans before any apply; never
apply the old combined configuration after splitting ownership.

For a new deployment, dispatch this workflow once with `shared` first so its
outputs exist. Then run `dev` as needed. `push` and pull requests only operate
on dev (pull requests only plan). Production is planned/applied only by an
explicit `workflow_dispatch` selecting `prod`; the apply job uses the GitHub
`prod` environment and waits for its required reviewers.

Dev starts with two active app instances in the private subnets and can scale
to three. Production also starts with two active app instances and can scale
to five. Both environments use the same Golden AMI via their launch templates.
The instances mount their environment-specific EFS access point at
`/mnt/veridox/pdfs`. The local MongoDB Compose service is profile-gated and is
not started by the EC2 bootstrap.

The ALB checks the Spring Boot readiness probe through the frontend at
`/actuator/health/readiness`. The probe waits for application startup but does
not make Auto Scaling replace an EC2 instance solely because an external
dependency such as MongoDB is unavailable. The ASG allows 10 minutes for
instance bootstrap before ELB health failures can trigger replacement.

## Destroying infrastructure

The manually dispatched `terraform-destroy.yml` workflow accepts `dev`, `prod`,
or `all`. The `all` target plans all three Terraform states, then destroys DEV,
PROD, and finally the shared platform resources (including the VPC, ECR
repositories and images, and EFS with all uploaded PDFs). The S3 Terraform state
bucket is intentionally retained. The workflow only asks you to select `dev`,
`prod`, or `all`; it displays the destroy plan before the apply job. The apply
job uses the protected `prod` GitHub Environment for `prod` and `all`, so
configure required reviewers there and review the plans before approving.

For local use, the scripts display the AWS account and plans, then require an
account-specific confirmation phrase (`DELETE ALL <12-digit-account-id>` for a
full destroy):

```bash
bash scripts/terraform-destroy.sh all
```

```powershell
.\scripts\terraform-destroy.ps1 -Environment all
```

The scripts also accept `dev` or `prod` to destroy only that environment.
Configure AWS credentials and Terraform access to the retained state bucket
before running either script.
