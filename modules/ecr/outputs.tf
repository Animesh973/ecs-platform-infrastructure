
output "repository_name" {
  value = aws_ecr_repository.veridox.name
}

output "repository_url" {
  value = aws_ecr_repository.veridox.repository_url
}

output "repository_arn" {
  value = aws_ecr_repository.veridox.arn
}
