resource "aws_launch_template" "veridox" {

  name_prefix   = "veridox-ha-"
  image_id      = var.ami_id
  instance_type = var.instance_type

  iam_instance_profile {
    name = var.instance_profile_name
  }

  vpc_security_group_ids = [
    var.ec2_security_group_id
  ]

  user_data = base64encode(
    templatefile("${path.module}/user_data.sh", {
      aws_region       = var.aws_region
      frontend_image   = var.frontend_image
      backend_image    = var.backend_image
      mongo_secret_arn = var.mongo_secret_arn
      efs_id           = var.efs_id
    })
  )

  tag_specifications {
    resource_type = "instance"

    tags = {
      Name    = "veridox-ha-instance"
      Project = "veridox"
    }
  }
}