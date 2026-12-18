output "alb_dns_name" {
  value = module.alb.alb_dns_names[var.environment]
}

output "asg_name" {
  value = module.ec2_asg.asg_names[var.environment]
}

output "launch_template_id" {
  value = module.ec2_asg.launch_template_ids[var.environment]
}

output "vpc_id" {
  value = module.vpc.vpc_id
}

output "frontend_ecr_repository_url" {
  value = module.ecr.frontend_repository_url
}

output "backend_ecr_repository_url" {
  value = module.ecr.backend_repository_url
}
