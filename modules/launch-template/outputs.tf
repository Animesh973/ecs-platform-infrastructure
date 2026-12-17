output "instance_id" {
  value = var.instance_type
}

output "launch_template_id" {
  value = aws_launch_template.veridox.id
}