variable "aws_region" {
  type = string
}

variable "environment" {
  type = string

  validation {
    condition     = var.environment == "dev"
    error_message = "The dev state can manage only the dev environment."
  }
}

variable "project_name" {
  type = string
}

variable "instance_type" {
  description = "EC2 instance type used by the dev Auto Scaling Group"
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
variable "sns_topic_arn"{
  type = string
}