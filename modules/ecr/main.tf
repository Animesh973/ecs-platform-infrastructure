
resource "aws_ecr_repository" "veridox" {
  name                 = var.project_name
  image_tag_mutability = var.image_tag_mutability

  image_scanning_configuration {
    scan_on_push = true
  }

  encryption_configuration {
    encryption_type = "AES256"

  }

  tags = {
    Name = "${var.project_name}-ecr"
  }
}
