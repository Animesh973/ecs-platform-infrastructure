
locals {
  environments = toset(["dev", "prod"])
}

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

# ECS Task Roles
resource "aws_iam_role" "task" {
  for_each = local.environments

  name               = "${var.project_name}-${each.key}-task-role"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_assume_role.json
}
