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

variable "alert_email" {
  description = "Email address for environment-specific infrastructure alerts"
  type        = string

  validation {
    condition     = length(trimspace(var.alert_email)) > 0
    error_message = "Set TF_VAR_alert_email to the address that should receive infrastructure alerts."
  }
}

variable "vpc_cidr" {
  description = "CIDR block for this environment's VPC"
  type        = string
}

variable "availability_zones" {
  description = "Availability zones for this environment"
  type        = list(string)
  default     = ["ap-southeast-2a", "ap-southeast-2b"]
}

variable "public_subnet_cidrs" {
  description = "CIDR blocks for public subnets"
  type        = list(string)
  default     = ["10.0.1.0/24", "10.0.2.0/24"]
}

variable "private_subnet_cidrs" {
  description = "CIDR blocks for private subnets"
  type        = list(string)
  default     = ["10.0.11.0/24", "10.0.12.0/24"]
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
