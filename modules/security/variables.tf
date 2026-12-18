variable "vpc_id" {
  description = "ID of this environment's VPC"
  type        = string
}

variable "project_name" {
  description = "Project name"
  type        = string
  default     = "veridox"
}

variable "environments" {
  description = "Environments protected by these security groups"
  type        = set(string)
  default     = ["dev", "prod"]
}

variable "app_port" {
  description = "HTTP port exposed by the Nginx frontend container on EC2 instances"
  type        = number
  default     = 80
}

variable "public_ingress_cidrs" {
  description = "CIDRs allowed to access the public ALBs"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}
