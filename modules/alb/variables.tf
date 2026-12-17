
variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Environment managed by this ALB module instance"
  type        = string
}

variable "vpc_id" {
  description = "Shared VPC ID"
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs for ALBs"
  type        = list(string)
}

variable "dev_alb_sg_id" {
  description = "Dev ALB security group ID"
  type        = string
}

variable "prod_alb_sg_id" {
  description = "Prod ALB security group ID"
  type        = string
}

variable "app_port" {
  description = "HTTP port exposed by the Nginx frontend container on EC2 instances"
  type        = number
  default     = 80
}
