variable "aws_region" {
  type = string
}

variable "project_name" {
  type = string
}
variable "vpc_cidr" {
  type    = string
  default = "10.0.0.0/16"
}
variable "availability_zones" {
  description = "Availability zones for the shared VPC"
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
variable "alert_email" {
  description = "Email address for receiving alerts"
  type        = string
}

variable "force_delete_ecr_images" {
  description = "Allow the full destroy workflow to delete images with shared ECR repositories"
  type        = bool
  default     = false
}
