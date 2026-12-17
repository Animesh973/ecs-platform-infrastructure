variable "vpc_id" {
  description = "ID of the shared VPC"
  type        = string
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
