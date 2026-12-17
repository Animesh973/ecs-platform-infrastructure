locals {
  environments = toset([var.environment])
}

# Automatically scale EC2 instances based on average CPU utilization
resource "aws_autoscaling_policy" "cpu" {
  for_each = local.environments

  name                      = "${each.key}-ec2-cpu-scaling"
  autoscaling_group_name    = var.asg_names[each.key]
  policy_type               = "TargetTrackingScaling"
  estimated_instance_warmup = 180

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }

    target_value = var.cpu_target
  }
}

# Automatically scale EC2 instances based on ALB requests per target
resource "aws_autoscaling_policy" "alb_requests" {
  for_each = local.environments

  name                      = "${each.key}-alb-request-scaling"
  autoscaling_group_name    = var.asg_names[each.key]
  policy_type               = "TargetTrackingScaling"
  estimated_instance_warmup = 180

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ALBRequestCountPerTarget"
      resource_label         = var.alb_resource_labels[each.key]
    }

    target_value = var.alb_requests_per_target
  }
}
