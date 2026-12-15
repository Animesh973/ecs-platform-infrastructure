
locals {
  environments = toset(["dev", "prod"])
}

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

# Trust policy: allows ECS tasks to assume these roles
data "aws_iam_policy_document" "ecs_tasks_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

# ECS Task Execution Roles
resource "aws_iam_role" "execution" {
  for_each = local.environments

  name               = "${var.project_name}-${each.key}-execution-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume_role.json
}

# AWS managed policy for ECR image pulling and CloudWatch logging
resource "aws_iam_role_policy_attachment" "execution_policy" {
  for_each = local.environments

  role = aws_iam_role.execution[each.key].name

  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

resource "aws_iam_role_policy" "execution_ssm" {
  for_each = local.environments

  name = "${var.project_name}-${each.key}-execution-ssm-policy"
  role = aws_iam_role.execution[each.key].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:GetParameters"
        ]
        Resource = [
          "arn:aws:ssm:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:parameter/veridox/${each.key}/application/*"
        ]
      },
      {
        Effect   = "Allow"
        Action   = "kms:Decrypt"
        Resource = "arn:aws:kms:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:alias/aws/ssm"
      }
    ]
  })
}

# ECS Task Roles
resource "aws_iam_role" "task" {
  for_each = local.environments

  name               = "${var.project_name}-${each.key}-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume_role.json
}

resource "aws_iam_role_policy" "task_efs" {
  for_each = local.environments

  name = "${var.project_name}-${each.key}-task-efs-policy"
  role = aws_iam_role.task[each.key].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "elasticfilesystem:ClientMount",
          "elasticfilesystem:ClientWrite",
          "elasticfilesystem:ClientRootChange"
        ]
        Resource = [
          var.efs_file_system_arn,
          var.efs_access_point_arns[each.key]
        ]
      },
      {
        Effect = "Allow"
        Action = [
          "ssmmessages:CreateControlChannel",
          "ssmmessages:CreateDataChannel",
          "ssmmessages:OpenControlChannel",
          "ssmmessages:OpenDataChannel"
        ]
        Resource = "*"
      }
    ]
  })
}
