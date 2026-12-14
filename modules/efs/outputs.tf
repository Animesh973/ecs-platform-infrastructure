output "file_system_id" {
  description = "EFS file system ID"
  value       = aws_efs_file_system.this.id
}

output "file_system_arn" {
  description = "EFS file system ARN"
  value       = aws_efs_file_system.this.arn
}

output "access_point_ids" {
  description = "EFS access point IDs per environment"
  value = {
    for environment, access_point in aws_efs_access_point.app :
    environment => access_point.id
  }
}

output "access_point_arns" {
  description = "EFS access point ARNs per environment"
  value = {
    for environment, access_point in aws_efs_access_point.app :
    environment => access_point.arn
  }
}
