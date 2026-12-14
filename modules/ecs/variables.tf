
variable "project_name" {
  description = "Project name"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnet IDs"
  type        = list(string)
}

variable "dev_ecs_sg_id" {
  description = "Dev ECS security group"
  type        = string
}

variable "prod_ecs_sg_id" {
  description = "Prod ECS security group"
  type        = string
}

variable "repository_url" {
  description = "ECR repository URL"
  type        = string
}

variable "execution_role_arns" {
  description = "ECS execution role ARNs"
  type        = map(string)
}

variable "task_role_arns" {
  description = "ECS task role ARNs"
  type        = map(string)
}

variable "target_group_arns" {
  description = "ALB target group ARNs"
  type        = map(string)
}

variable "efs_file_system_id" {
  description = "EFS file system ID for persistent PDF storage"
  type        = string
}

variable "efs_access_point_ids" {
  description = "EFS access point IDs per environment"
  type        = map(string)
}

variable "application_parameter_arns" {
  description = "SSM parameter ARNs for application configuration"
  type        = map(map(string))
}

variable "app_port" {
  description = "Spring Boot application port"
  type        = number
  default     = 8081
}

variable "desired_counts" {
  description = "Desired ECS task count per environment"
  type        = map(number)
  default = {
    dev  = 1
    prod = 2
  }
}

variable "image_tags" {
  description = "Docker image tags per environment"
  type        = map(string)
  default = {
    dev  = "dev"
    prod = "prod"
  }
}
