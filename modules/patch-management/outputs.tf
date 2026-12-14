output "patch_baseline_id" {
  description = "Patch baseline ID"
  value       = aws_ssm_patch_baseline.amazon_linux.id
}

output "maintenance_window_id" {
  description = "Maintenance window ID"
  value       = aws_ssm_maintenance_window.patch.id
}

output "patch_group" {
  description = "Patch group tag value"
  value       = aws_ssm_patch_group.this.patch_group
}
