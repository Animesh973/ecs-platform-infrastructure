variable "project_name" {
  description = "Name of the project"
  type        = string
}

variable "application_parameter_arns" {
  description = "SSM parameter ARNs per environment"
  type        = map(map(string))
}

variable "efs_file_system_arn" {
  description = "EFS file system ARN"
  type        = string
}

variable "efs_access_point_arns" {
  description = "EFS access point ARNs per environment"
  type        = map(string)
}