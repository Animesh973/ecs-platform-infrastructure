output "alb_dns_name" {
  value = module.alb.alb_dns_names[var.environment]
}

output "asg_name" {
  value = module.ec2_asg.asg_names[var.environment]
}

output "launch_template_id" {
  value = module.ec2_asg.launch_template_ids[var.environment]
}
