resource "aws_ssm_patch_baseline" "amazon_linux" {
  name             = "${var.project_name}-amazon-linux-patch-baseline"
  description      = "Approved security patches for Amazon Linux managed nodes"
  operating_system = "AMAZON_LINUX_2"

  approved_patches_compliance_level    = "CRITICAL"
  approved_patches_enable_non_security = false

  approval_rule {
    approve_after_days = 7
    compliance_level   = "CRITICAL"

    patch_filter {
      key    = "CLASSIFICATION"
      values = ["Security"]
    }

    patch_filter {
      key    = "PRODUCT"
      values = ["AmazonLinux2"]
    }
  }
}

resource "aws_ssm_patch_group" "this" {
  baseline_id = aws_ssm_patch_baseline.amazon_linux.id
  patch_group = "${var.project_name}-patch-group"
}

resource "aws_ssm_maintenance_window" "patch" {
  name              = "${var.project_name}-patch-window"
  description       = "Weekly automated patch window"
  schedule          = "cron(0 3 ? * SUN *)"
  schedule_timezone = "UTC"
  duration          = 3
  cutoff            = 1
}

resource "aws_ssm_maintenance_window_target" "patch" {
  window_id     = aws_ssm_maintenance_window.patch.id
  name          = "${var.project_name}-patch-target"
  description   = "Managed instances in the Veridox patch group"
  resource_type = "INSTANCE"

  targets {
    key    = "tag:PatchGroup"
    values = [aws_ssm_patch_group.this.patch_group]
  }
}

resource "aws_iam_role" "maintenance_window" {
  name = "${var.project_name}-patch-maintenance-role"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = "sts:AssumeRole"
        Principal = {
          Service = "ssm.amazonaws.com"
        }
      }
    ]
  })
}

resource "aws_iam_role_policy_attachment" "maintenance_window" {
  role       = aws_iam_role.maintenance_window.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonSSMMaintenanceWindowRole"
}

resource "aws_ssm_maintenance_window_task" "patch" {
  window_id        = aws_ssm_maintenance_window.patch.id
  name             = "${var.project_name}-patch-task"
  description      = "Install approved patches on managed instances"
  task_type        = "RUN_COMMAND"
  task_arn         = "AWS-RunPatchBaseline"
  priority         = 1
  service_role_arn = aws_iam_role.maintenance_window.arn
  max_concurrency  = "10%"
  max_errors       = "1"

  targets {
    key    = "WindowTargetIds"
    values = [aws_ssm_maintenance_window_target.patch.id]
  }

  task_invocation_parameters {
    run_command_parameters {
      parameter {
        name   = "Operation"
        values = ["Install"]
      }

      parameter {
        name   = "RebootOption"
        values = ["RebootIfNeeded"]
      }
    }
  }
}
