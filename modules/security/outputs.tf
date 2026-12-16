
output "dev_alb_sg_id" {
  value = aws_security_group.dev_alb.id
}

output "prod_alb_sg_id" {
  value = aws_security_group.prod_alb.id
}

output "dev_ecs_sg_id" {
  value = aws_security_group.dev_ecs.id
}

output "prod_ecs_sg_id" {
  value = aws_security_group.prod_ecs.id
}

output "ssm_endpoint_sg_id" {
  value = aws_security_group.ssm_endpoint.id
}

output "database_sg_id" {
  value = aws_security_group.database.id
}

output "efs_sg_id" {
  value = aws_security_group.efs.id
}
