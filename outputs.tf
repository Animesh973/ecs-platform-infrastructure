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

output "frontend_ecr_repository_url" {
  value = module.ecr.frontend_repository_url
}

output "backend_ecr_repository_url" {
  value = module.ecr.backend_repository_url
}

output "ec2_app_role_arns" {
  value = module.iam.ec2_app_role_arns
}

output "ec2_app_instance_profile_names" {
  value = module.iam.ec2_app_instance_profile_names
}

output "alb_dns_names" {
  value = module.alb.alb_dns_names
}

output "target_group_arns" {
  value = module.alb.target_group_arns
}

output "golden_ami_id" {
  value = module.ami_builder.golden_ami_id
}

output "image_pipeline_arn" {
  value = module.ami_builder.image_pipeline_arn
}

output "asg_names" {
  value = module.ec2_asg.asg_names
}

output "launch_template_ids" {
  value = module.ec2_asg.launch_template_ids
}
