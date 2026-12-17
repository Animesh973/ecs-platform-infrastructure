provider "aws" {
  region = var.aws_region

  default_tags {
    tags = {
      Project     = "Veridox-EC2-ASG-Platform"
      ManagedBy   = "Terraform"
      Environment = var.environment
    }
  }
}
