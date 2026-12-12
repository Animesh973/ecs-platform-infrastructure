output "scaling_target_ids" {
  value = {
    for environment, target in aws_appautoscaling_target.ecs :
    environment => target.id
  }
}

output "scaling_policy_arns" {
  value = {
    for environment, policy in aws_appautoscaling_policy.cpu :
    environment => policy.arn
  }
}