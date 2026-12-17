output "dev_alb_sg_id" {
  value = aws_security_group.alb["dev"].id
}

output "prod_alb_sg_id" {
  value = aws_security_group.alb["prod"].id
}

output "dev_app_sg_id" {
  value = aws_security_group.app["dev"].id
}

output "prod_app_sg_id" {
  value = aws_security_group.app["prod"].id
}

output "ssm_endpoint_sg_id" {
  value = aws_security_group.ssm_endpoint.id
}

output "efs_sg_id" {
  value = aws_security_group.efs.id
}
