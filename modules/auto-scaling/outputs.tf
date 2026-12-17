output "cpu_scaling_policy_arns" {
  value = {
    for environment, policy in aws_autoscaling_policy.cpu :
    environment => policy.arn
  }
}

output "alb_scaling_policy_arns" {
  value = {
    for environment, policy in aws_autoscaling_policy.alb_requests :
    environment => policy.arn
  }
}
