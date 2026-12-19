# Veridox Terraform infrastructure

DEV and PROD are self-contained Terraform stacks with independent S3 state
keys:

- DEV: `ecs-platform/dev.tfstate`
- PROD: `ecs-platform/prod.tfstate`

Each environment owns its VPC, subnets, NAT gateway, security groups, SSM
endpoints, ECR repositories, EFS filesystem and access point, Golden AMI
builder, patch management, alert topic, ALB, EC2 Auto Scaling Group, and
monitoring. Destroying one environment does not inspect or destroy the other.
Because EFS is now environment-specific, DEV and PROD do not share PDF storage.

The independent stacks are simpler to deploy and destroy, but duplicate
resources and increase AWS costs. In particular, each environment has its own
NAT gateway, EFS filesystem, interface endpoints, and AMI pipeline. The state
bucket `demo-bucket-vk-18` is retained.

## Deploying

The `Terraform Infrastructure CI/CD` workflow accepts `dev` or `prod` for a
manual dispatch. Pushes to `main` continue to plan and apply DEV; PROD requires
an explicit dispatch and uses the protected `prod` GitHub Environment.

Set the repository Actions secret `ALERT_EMAIL` to the address that should
receive CloudWatch alarm notifications. The environment roots pass their own
ECR repository names to SSM, so the application deployment workflow continues
to publish to the selected environment's repositories.

Each environment starts with two EC2 instances and allows a maximum of three.
If the ALB target group reports no healthy targets for two consecutive
one-minute periods, a CloudWatch alarm increases the Auto Scaling Group's
desired capacity by one. The ALB routes requests to healthy registered targets.
The third instance remains after recovery; reduce the desired capacity to two
manually if you want to scale back in. This failover alarm is separate from the
disabled instance-refresh and CPU/request-based scaling policies.

## Moving from the former shared stack

The old root configuration and state key `ecs-platform/terraform.tfstate` are
retained for inspecting or cleaning up resources from the previous layout, but
new environment workflows no longer use them. Before deploying the new
environment roots, inspect the old shared state. If it still contains managed
resources, review and clean it up separately; do not apply the new stacks
blindly alongside the old resources.

The first environment plan may replace resources that previously depended on
the shared VPC, and the new EFS filesystems do not copy existing PDFs. Review
the complete plan and preserve any data that must be kept before applying.
Terraform state files should be backed up before any state migration or
destruction.

## Destroying an environment

Run the manually dispatched `Destroy Terraform Environment` workflow and
select `dev` or `prod`. It plans and removes only the selected environment.
The protected DEV/PROD GitHub Environment controls approval. The plan includes
that environment's networking, ECR repositories and images, EFS filesystem
and uploaded PDFs, and application resources. The state bucket remains.

For local use, the scripts display the account and plan, then require an
account-specific confirmation phrase:

```bash
TF_VAR_alert_email="alerts@example.com" bash scripts/terraform-destroy.sh dev
```

```powershell
$env:TF_VAR_alert_email = "alerts@example.com"
.\scripts\terraform-destroy.ps1 -Environment prod
```

Configure AWS credentials and Terraform access to the state bucket before
running either script. The legacy shared root is not part of these commands.
