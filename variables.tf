variable "aws_region" {
  type = string
}
variable "environment" {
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

variable "application_parameters" {
  description = "Application configuration values for each environment"
  type = map(object({
    mongodb_uri          = string
    groq_api_key         = string
    groq_base_url        = string
    groq_chat_model      = string
    groq_analysis_model  = string
    groq_temperature     = string
    google_client_id     = string
    google_client_secret = string
    jwt_secret           = string
    jwt_expiration       = string
    app_frontend_url     = string
    brevo_api_key        = string
    email_sender         = string
    email_sender_name    = string
  }))
  sensitive = true
}