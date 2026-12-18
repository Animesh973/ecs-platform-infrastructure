variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environments" {
  description = "Environments with access points on this file system"
  type        = set(string)
  default     = ["dev", "prod"]
}

variable "private_subnet_ids" {
  description = "Private subnet IDs for EFS mount targets"
  type        = list(string)
}

variable "efs_security_group_id" {
  description = "Security group ID for EFS mount targets"
  type        = string
}
