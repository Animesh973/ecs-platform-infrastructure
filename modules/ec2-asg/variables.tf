variable "project_name" {
  description = "Project name"
  type        = string
}

variable "environment" {
  description = "Environment managed by this Auto Scaling Group module instance"
  type        = string
}

variable "aws_region" {
  description = "AWS region"
  type        = string
}

variable "golden_ami_id" {
  description = "Golden AMI ID built with Docker, Compose, AWS CLI, and EFS utils"
  type        = string
}

variable "private_subnet_ids" {
  description = "Private subnet IDs for Auto Scaling Group instances"
  type        = list(string)
}

variable "dev_app_sg_id" {
  description = "Security group ID for Dev EC2 instances"
  type        = string
}

variable "prod_app_sg_id" {
  description = "Security group ID for Prod EC2 instances"
  type        = string
}

variable "instance_profile_names" {
  description = "IAM instance profile names per environment"
  type        = map(string)
}

variable "target_group_arns" {
  description = "ALB target group ARNs per environment"
  type        = map(string)
}

variable "frontend_repository_url" {
  description = "ECR repository URL for the frontend image"
  type        = string
}

variable "backend_repository_url" {
  description = "ECR repository URL for the backend image"
  type        = string
}

variable "efs_file_system_id" {
  description = "Shared EFS file system ID for PDF storage"
  type        = string
}

variable "efs_access_point_ids" {
  description = "EFS access point IDs per environment"
  type        = map(string)
}

variable "patch_group" {
  description = "SSM PatchGroup tag value for automated patching"
  type        = string
}

variable "instance_types" {
  description = "EC2 instance type per environment"
  type        = map(string)
  default = {
    dev  = "t3.small"
    prod = "c7i-flex.large"
  }
}

variable "min_capacity" {
  description = "Minimum number of EC2 instances per environment"
  type        = map(number)
  default = {
    dev  = 1
    prod = 2
  }
}

variable "max_capacity" {
  description = "Maximum number of EC2 instances per environment"
  type        = map(number)
  default = {
    dev  = 3
    prod = 5
  }
}

variable "desired_capacity" {
  description = "Initial desired number of EC2 instances per environment"
  type        = map(number)
  default = {
    dev  = 1
    prod = 2
  }
}
