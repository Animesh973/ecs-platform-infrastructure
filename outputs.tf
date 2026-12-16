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

output "ssm_vpc_endpoint_id" {
  value = aws_vpc_endpoint.ssm.id
}

output "dev_alb_sg_id" {
  value = module.security.dev_alb_sg_id
}

output "prod_alb_sg_id" {
  value = module.security.prod_alb_sg_id
}

output "dev_ecs_sg_id" {
  value = module.security.dev_ecs_sg_id
}

output "prod_ecs_sg_id" {
  value = module.security.prod_ecs_sg_id
}

output "database_sg_id" {
  value = module.security.database_sg_id
}

output "efs_sg_id" {
  value = module.security.efs_sg_id
}

output "ecr_repository_url" {
  value = module.ecr.repository_url
}

output "ecr_repository_name" {
  value = module.ecr.repository_name
}

output "ecs_execution_role_arns" {
  value = module.iam.execution_role_arns
}

output "ecs_task_role_arns" {
  value = module.iam.task_role_arns
}
output "alb_dns_names" {
  value = module.alb.alb_dns_names
}
output "target_group_arns" {
  value = module.alb.target_group_arns
}

output "ecs_cluster_names" {
  value = module.ecs.cluster_names
}

output "ecs_service_names" {
  value = module.ecs.service_names
}
