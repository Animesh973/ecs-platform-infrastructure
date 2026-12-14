output "parameter_arns" {
  description = "SSM parameter ARNs keyed by application configuration name"
  value = {
    for name, parameter in aws_ssm_parameter.application :
    name => parameter.arn
  }
}
