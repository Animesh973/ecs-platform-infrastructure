locals {
  environments = {
    (var.environment) = {
      security_group_id = var.app_security_group_id
    }
  }

  ecr_registry = split("/", var.backend_repository_url)[0]
}

# SSM Deployment Parameters (initialized by Terraform, updated by CI/CD)
resource "aws_ssm_parameter" "frontend_image" {
  for_each = local.environments

  name  = "/veridox/${each.key}/deployment/frontend-image"
  type  = "String"
  value = "${var.frontend_repository_url}:${each.key}"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "backend_image" {
  for_each = local.environments

  name  = "/veridox/${each.key}/deployment/backend-image"
  type  = "String"
  value = "${var.backend_repository_url}:${each.key}"

  lifecycle {
    ignore_changes = [value]
  }
}

resource "aws_ssm_parameter" "frontend_ecr_repo" {
  for_each = local.environments

  name  = "/veridox/${each.key}/deployment/frontend-ecr-repository"
  type  = "String"
  value = split("/", var.frontend_repository_url)[1]
}

resource "aws_ssm_parameter" "backend_ecr_repo" {
  for_each = local.environments

  name  = "/veridox/${each.key}/deployment/backend-ecr-repository"
  type  = "String"
  value = split("/", var.backend_repository_url)[1]
}

resource "aws_ssm_parameter" "asg_name" {
  for_each = local.environments

  name  = "/veridox/${each.key}/deployment/asg-name"
  type  = "String"
  value = "${var.project_name}-${each.key}-asg"
}

# Launch Templates using the Golden AMI
resource "aws_launch_template" "app" {
  for_each = local.environments

  name_prefix   = "${var.project_name}-${each.key}-lt-"
  image_id      = var.golden_ami_id
  instance_type = var.instance_types[each.key]

  iam_instance_profile {
    name = var.instance_profile_names[each.key]
  }

  vpc_security_group_ids = [each.value.security_group_id]

  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 2
  }

  user_data = base64encode(templatefile("${path.module}/user_data.sh.tftpl", {
    aws_region          = var.aws_region
    environment         = each.key
    ecr_registry        = local.ecr_registry
    efs_file_system_id  = var.efs_file_system_id
    efs_access_point_id = var.efs_access_point_ids[each.key]
  }))

  tag_specifications {
    resource_type = "instance"
    tags = {
      Name        = "${var.project_name}-${each.key}-app"
      Project     = var.project_name
      Environment = each.key
      PatchGroup  = var.patch_group
    }
  }

  tag_specifications {
    resource_type = "volume"
    tags = {
      Name        = "${var.project_name}-${each.key}-app-vol"
      Project     = var.project_name
      Environment = each.key
    }
  }

  lifecycle {
    create_before_destroy = true
  }
}

# Environment-specific Auto Scaling Group starts at its configured capacity.
resource "aws_autoscaling_group" "app" {
  for_each = local.environments

  name                      = "${var.project_name}-${each.key}-asg"
  vpc_zone_identifier       = var.private_subnet_ids
  target_group_arns         = [var.target_group_arns[each.key]]
  health_check_type         = "ELB"
  health_check_grace_period = 600

  min_size         = var.min_capacity[each.key]
  max_size         = var.max_capacity[each.key]
  desired_capacity = var.desired_capacity[each.key]

  enabled_metrics = [
    "GroupDesiredCapacity",
    "GroupInServiceInstances",
    "GroupTotalInstances"
  ]

  launch_template {
    id      = aws_launch_template.app[each.key].id
    version = "$Latest"
  }

  # Temporarily disable Terraform-managed rolling refreshes.
  # instance_refresh {
  #   strategy = "Rolling"
  #   preferences {
  #     min_healthy_percentage = 50
  #     instance_warmup        = 180
  #   }
  # }

  tag {
    key                 = "Name"
    value               = "${var.project_name}-${each.key}-app"
    propagate_at_launch = true
  }

  tag {
    key                 = "Project"
    value               = var.project_name
    propagate_at_launch = true
  }

  tag {
    key                 = "Environment"
    value               = each.key
    propagate_at_launch = true
  }

  tag {
    key                 = "PatchGroup"
    value               = var.patch_group
    propagate_at_launch = true
  }

  lifecycle {
    ignore_changes = [desired_capacity]
  }
}
