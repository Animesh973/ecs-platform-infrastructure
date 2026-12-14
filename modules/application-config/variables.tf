variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Deployment environment"
  type        = string
}

variable "parameters" {
  description = "Application configuration parameter values"
  type        = map(string)
}
