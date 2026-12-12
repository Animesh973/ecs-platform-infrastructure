locals {
  environments = toset(["dev", "prod"])
}

# Register ECS services for automatic scaling
resource "aws_appautoscaling_target" "ecs" {
  for_each = local.environments

  min_capacity = var.min_capacity[each.key]
  max_capacity = var.max_capacity[each.key]

  resource_id = "service/${var.cluster_names[each.key]}/${var.service_names[each.key]}"

  scalable_dimension = "ecs:service:DesiredCount"
  service_namespace  = "ecs"
}

# Scale ECS tasks based on CPU utilization
resource "aws_appautoscaling_policy" "cpu" {
  for_each = local.environments

  name               = "${each.key}-cpu-scaling"
  policy_type        = "TargetTrackingScaling"
  resource_id        = aws_appautoscaling_target.ecs[each.key].resource_id
  scalable_dimension = aws_appautoscaling_target.ecs[each.key].scalable_dimension
  service_namespace  = aws_appautoscaling_target.ecs[each.key].service_namespace

  target_tracking_scaling_policy_configuration {
    target_value       = var.cpu_target
    scale_out_cooldown = 60
    scale_in_cooldown  = 300

    predefined_metric_specification {
      predefined_metric_type = "ECSServiceAverageCPUUtilization"
    }
  }
}