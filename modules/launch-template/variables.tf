
variable "instance_profile_name" {
  description = "The name of the instance profile to use."
  type        = string
}

variable "ami_id" {
  description = "The ID of the AMI to use for the launch template."
  type        = string
}

variable "aws_region" {
  description = "The AWS region to use for the launch template."
  type        = string
}
variable "instance_type" {
  type = string
}
variable "frontend_image" {
  description = "The name of the key pair to use for SSH access."
  type        = string
}
variable "backend_image" {
  description = "The name of the key pair to use for SSH access."
  type        = string
}
variable "ec2_security_group_id" {
  description = "A list of security group IDs to associate with the instances."
  type        = string
}

variable "mongo_secret_arn" {
  description = "The ARN of the secret containing the MongoDB credentials."
  type        = string
  default     = ""
}
variable "efs_id" {
  type = string
}