locals {
  environments = toset([var.environment])
}

data "aws_caller_identity" "current" {}

data "aws_region" "current" {}

data "aws_iam_policy_document" "ec2_assume_role" {
  statement {
    effect = "Allow"

    principals {
      type        = "Service"
      identifiers = ["ec2.amazonaws.com"]
    }

    actions = ["sts:AssumeRole"]
  }
}

# EC2 application host IAM roles (dev & prod)
resource "aws_iam_role" "ec2_app" {
  for_each = local.environments

  name               = "${var.project_name}-${each.key}-ec2-app-role"
  assume_role_policy = data.aws_iam_policy_document.ec2_assume_role.json
}

resource "aws_iam_instance_profile" "ec2_app" {
  for_each = local.environments

  name = "${var.project_name}-${each.key}-ec2-app-profile"
  role = aws_iam_role.ec2_app[each.key].name
}

resource "aws_iam_role_policy_attachment" "ec2_ssm_core" {
  for_each = local.environments

  role       = aws_iam_role.ec2_app[each.key].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy_attachment" "ec2_ecr_read" {
  for_each = local.environments

  role       = aws_iam_role.ec2_app[each.key].name
  policy_arn = "arn:aws:iam::aws:policy/AmazonEC2ContainerRegistryReadOnly"
}

resource "aws_iam_role_policy_attachment" "ec2_cloudwatch_agent" {
  for_each = local.environments

  role       = aws_iam_role.ec2_app[each.key].name
  policy_arn = "arn:aws:iam::aws:policy/CloudWatchAgentServerPolicy"
}

resource "aws_iam_role_policy" "ec2_app_access" {
  for_each = local.environments

  name = "${var.project_name}-${each.key}-ec2-app-access-policy"
  role = aws_iam_role.ec2_app[each.key].id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "ssm:GetParameter",
          "ssm:GetParameters",
          "ssm:GetParametersByPath"
        ]
        Resource = [
          "arn:aws:ssm:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:parameter/veridox/${each.key}/*"
        ]
      },
      {
        Effect   = "Allow"
        Action   = "kms:Decrypt"
        Resource = "arn:aws:kms:${data.aws_region.current.region}:${data.aws_caller_identity.current.account_id}:alias/aws/ssm"
      },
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
        Effect   = "Allow"
        Action   = ["sns:Publish"]
        Resource = "*"
      }
    ]
  })
}
