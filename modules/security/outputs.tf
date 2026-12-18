output "alb_sg_ids" {
  value = {
    for environment, security_group in aws_security_group.alb :
    environment => security_group.id
  }
}

output "app_sg_ids" {
  value = {
    for environment, security_group in aws_security_group.app :
    environment => security_group.id
  }
}

output "dev_alb_sg_id" {
  value = try(aws_security_group.alb["dev"].id, null)
}

output "prod_alb_sg_id" {
  value = try(aws_security_group.alb["prod"].id, null)
}

output "dev_app_sg_id" {
  value = try(aws_security_group.app["dev"].id, null)
}

output "prod_app_sg_id" {
  value = try(aws_security_group.app["prod"].id, null)
}

output "ssm_endpoint_sg_id" {
  value = aws_security_group.ssm_endpoint.id
}

output "efs_sg_id" {
  value = aws_security_group.efs.id
}
