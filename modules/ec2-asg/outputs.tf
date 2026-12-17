output "asg_names" {
  description = "Auto Scaling Group names per environment"
  value = {
    for environment, asg in aws_autoscaling_group.app :
    environment => asg.name
  }
}

output "asg_arns" {
  description = "Auto Scaling Group ARNs per environment"
  value = {
    for environment, asg in aws_autoscaling_group.app :
    environment => asg.arn
  }
}

output "launch_template_ids" {
  description = "Launch Template IDs per environment"
  value = {
    for environment, lt in aws_launch_template.app :
    environment => lt.id
  }
}
