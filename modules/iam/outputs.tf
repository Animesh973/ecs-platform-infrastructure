output "ec2_app_role_arns" {
  description = "EC2 application IAM role ARNs per environment"
  value = {
    for environment, role in aws_iam_role.ec2_app :
    environment => role.arn
  }
}

output "ec2_app_instance_profile_names" {
  description = "EC2 application instance profile names per environment"
  value = {
    for environment, profile in aws_iam_instance_profile.ec2_app :
    environment => profile.name
  }
}
