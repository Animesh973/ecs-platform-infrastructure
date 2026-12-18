
variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Environment managed by this ALB module instance"
  type        = string
}

variable "vpc_id" {
  description = "Environment VPC ID"
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs for ALBs"
  type        = list(string)
}

variable "alb_sg_id" {
  description = "ALB security group ID"
  type        = string
}

variable "app_port" {
  description = "HTTP port exposed by the Nginx frontend container on EC2 instances"
  type        = number
  default     = 80
}
