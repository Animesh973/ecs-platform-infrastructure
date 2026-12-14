resource "aws_ssm_parameter" "application" {
  for_each = toset(nonsensitive(keys(var.parameters)))

  name        = "/veridox/${var.environment}/application/${each.key}"
  description = "Veridox ${var.environment} application configuration"
  type        = "SecureString"
  value       = each.value
  overwrite   = true

  tags = {
    Project     = var.project_name
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}
