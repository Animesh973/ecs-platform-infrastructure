mock_provider "aws" {}

run "sticky_sessions_are_enabled" {
  command = plan

  variables {
    project_name      = "veridox"
    vpc_id            = "vpc-1234567890"
    public_subnet_ids = ["subnet-1234567890", "subnet-0987654321"]
    dev_alb_sg_id     = "sg-dev-alb"
    prod_alb_sg_id    = "sg-prod-alb"
  }

  assert {
    condition     = aws_lb_target_group.app["dev"].stickiness[0].enabled == true
    error_message = "Dev target group must enable ALB sticky sessions."
  }

  assert {
    condition     = aws_lb_target_group.app["prod"].stickiness[0].enabled == true
    error_message = "Prod target group must enable ALB sticky sessions."
  }
}
