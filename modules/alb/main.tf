
locals {
  environments = {
    (var.environment) = {
      security_group_id = var.environment == "dev" ? var.dev_alb_sg_id : var.prod_alb_sg_id
    }
  }
}

# Create Dev and Prod Application Load Balancers
resource "aws_lb" "app" {
  for_each = local.environments

  name               = "${var.project_name}-${each.key}-alb"
  internal           = false
  load_balancer_type = "application"

  security_groups = [each.value.security_group_id]
  subnets         = var.public_subnet_ids

  enable_deletion_protection = false

  tags = {
    Name        = "${var.project_name}-${each.key}-alb"
    Environment = each.key
  }
}

# Create target groups
resource "aws_lb_target_group" "app" {
  for_each = local.environments

  name        = "${var.project_name}-${each.key}-tg"
  port        = var.app_port
  protocol    = "HTTP"
  target_type = "instance"
  vpc_id      = var.vpc_id

  stickiness {
    enabled         = true
    type            = "lb_cookie"
    cookie_duration = 86400
  }

  health_check {
    enabled             = true
    path                = "/actuator/health/readiness"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    timeout             = 5
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = {
    Name        = "${var.project_name}-${each.key}-tg"
    Environment = each.key
  }
}

# Create HTTP listeners
resource "aws_lb_listener" "http" {
  for_each = local.environments

  load_balancer_arn = aws_lb.app[each.key].arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app[each.key].arn
  }
}
