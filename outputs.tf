output "aws_region" {
  description = "AWS region used by this platform"
  value       = var.aws_region
}

output "project_name" {
  description = "Project name"
  value       = var.project_name
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "public_subnet_ids" {
  value = module.vpc.public_subnet_ids
}

output "private_subnet_ids" {
  value = module.vpc.private_subnet_ids
}

output "nat_gateway_id" {
  value = module.vpc.nat_gateway_id
}

output "nat_gateway_public_ip" {
  description = "Add this Elastic IP to MongoDB Atlas Network Access so all EC2 instances can reach Atlas"
  value       = module.vpc.nat_gateway_public_ip
}

output "ssm_vpc_endpoint_id" {
  value = aws_vpc_endpoint.ssm.id
}

output "ssm_messages_vpc_endpoint_id" {
  value = aws_vpc_endpoint.ssm_messages.id
}

output "ec2_messages_vpc_endpoint_id" {
  value = aws_vpc_endpoint.ec2_messages.id
}

output "dev_alb_sg_id" {
  value = module.security.dev_alb_sg_id
}

output "prod_alb_sg_id" {
  value = module.security.prod_alb_sg_id
}

output "dev_app_sg_id" {
  value = module.security.dev_app_sg_id
}

output "prod_app_sg_id" {
  value = module.security.prod_app_sg_id
}

output "efs_sg_id" {
  value = module.security.efs_sg_id
}

output "efs_file_system_id" {
  value = module.efs.file_system_id
}

output "efs_file_system_arn" {
  value = module.efs.file_system_arn
}

output "efs_access_point_ids" {
  value = module.efs.access_point_ids
}

output "efs_access_point_arns" {
  value = module.efs.access_point_arns
}

output "frontend_ecr_repository_url" {
  value = module.ecr.frontend_repository_url
}

output "backend_ecr_repository_url" {
  value = module.ecr.backend_repository_url
}

output "patch_group" {
  value = module.patch_management.patch_group
}

output "sns_topic_arn" {
  value = module.notifications.topic_arn
}

output "golden_ami_id" {
  value = module.ami_builder.golden_ami_id
}

output "image_pipeline_arn" {
  value = module.ami_builder.image_pipeline_arn
}
