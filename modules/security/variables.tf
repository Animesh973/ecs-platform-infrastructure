
variable "vpc_id" {
  description = "ID of the shared VPC"
  type        = string
}

variable "app_port" {
  description = "Spring Boot application port"
  type        = number
  default     = 8081
}

variable "db_port" {
  description = "Database listening port"
  type        = number
  default     = 3306
}

variable "public_ingress_cidrs" {
  description = "CIDRs allowed to access the public ALBs"
  type        = list(string)
  default     = ["0.0.0.0/0"]
}
