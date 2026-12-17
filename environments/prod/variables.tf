variable "aws_region" {
  type = string
}

variable "environment" {
  type = string

  validation {
    condition     = var.environment == "prod"
    error_message = "The prod state can manage only the prod environment."
  }
}

variable "project_name" {
  type = string
}

variable "instance_type" {
  description = "EC2 instance type used by the prod Auto Scaling Group"
  type        = string
}

variable "min_capacity" {
  type = number
}

variable "desired_capacity" {
  type = number
}

variable "max_capacity" {
  type = number
}
