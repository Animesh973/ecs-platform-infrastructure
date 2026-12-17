variable "project_name" {
  description = "Project name"
  type        = string
}

variable "aws_region" {
  description = "AWS region for AMI distribution"
  type        = string
}

variable "vpc_id" {
  description = "VPC ID for the Image Builder instance"
  type        = string
}

variable "subnet_id" {
  description = "Private subnet ID with NAT access for the Image Builder instance"
  type        = string
}

variable "ssm_endpoint_security_group_id" {
  description = "Security group ID attached to the SSM interface endpoint"
  type        = string
}

variable "builder_instance_type" {
  description = "EC2 instance type used while building the Golden AMI"
  type        = string
  default     = "c7i-flex.large"
}

variable "recipe_version" {
  description = "Semantic version of the Image Builder recipe"
  type        = string
  default     = "1.0.0"
}
