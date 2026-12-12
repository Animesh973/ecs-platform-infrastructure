
output "execution_role_arns" {
  description = "ECS task execution role ARNs"
  value = {
    for environment, role in aws_iam_role.execution :
    environment => role.arn
  }
}

output "task_role_arns" {
  description = "ECS task role ARNs"
  value = {
    for environment, role in aws_iam_role.task :
    environment => role.arn
  }
}
