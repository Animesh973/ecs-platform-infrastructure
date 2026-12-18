locals {
  environments = var.environments

  alb_ingress_rules = {
    for pair in flatten([
      for env in local.environments : [
        for cidr in var.public_ingress_cidrs : {
          key  = "${env}-${cidr}"
          env  = env
          cidr = cidr
        }
      ]
    ]) : pair.key => pair
  }

  app_outbound_ports = {
    https   = 443
    http    = 80
    mongodb = 27017
  }

  app_egress_rules = {
    for pair in flatten([
      for env in local.environments : [
        for proto_name, port in local.app_outbound_ports : {
          key  = "${env}-${proto_name}"
          env  = env
          port = port
        }
      ]
    ]) : pair.key => pair
  }
}

# ALB Security Groups (dev & prod)
resource "aws_security_group" "alb" {
  for_each = local.environments

  name        = "${var.project_name}-${each.key}-alb-sg"
  description = "Allow public traffic to ${each.key} ALB"
  vpc_id      = var.vpc_id

  tags = {
    Name        = "${var.project_name}-${each.key}-alb-sg"
    Environment = each.key
  }
}

# EC2 App Security Groups (dev & prod)
resource "aws_security_group" "app" {
  for_each = local.environments

  name        = "${var.project_name}-${each.key}-app-sg"
  description = "Allow traffic only from ${each.key} ALB to ${each.key} EC2 instances"
  vpc_id      = var.vpc_id

  tags = {
    Name        = "${var.project_name}-${each.key}-app-sg"
    Environment = each.key
  }
}

# SSM interface endpoint security group
resource "aws_security_group" "ssm_endpoint" {
  name        = "${var.project_name}-ssm-endpoint-sg"
  description = "Allow EC2 instances to reach the SSM interface endpoint"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.project_name}-ssm-endpoint-sg"
  }
}

# EFS Security Group
resource "aws_security_group" "efs" {
  name        = "${var.project_name}-efs-sg"
  description = "Allow NFS access from EC2 app instances"
  vpc_id      = var.vpc_id

  tags = {
    Name = "${var.project_name}-efs-sg"
  }
}

# ALB Public Ingress (HTTP & HTTPS)
resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  for_each = local.alb_ingress_rules

  security_group_id = aws_security_group.alb[each.value.env].id
  cidr_ipv4         = each.value.cidr
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  for_each = local.alb_ingress_rules

  security_group_id = aws_security_group.alb[each.value.env].id
  cidr_ipv4         = each.value.cidr
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

# ALB <-> EC2 App Instances
resource "aws_vpc_security_group_ingress_rule" "app_from_alb" {
  for_each = local.environments

  security_group_id            = aws_security_group.app[each.key].id
  referenced_security_group_id = aws_security_group.alb[each.key].id
  from_port                    = var.app_port
  to_port                      = var.app_port
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "alb_to_app" {
  for_each = local.environments

  security_group_id            = aws_security_group.alb[each.key].id
  referenced_security_group_id = aws_security_group.app[each.key].id
  from_port                    = var.app_port
  to_port                      = var.app_port
  ip_protocol                  = "tcp"
}

# EFS NFS access from EC2 App Instances
resource "aws_vpc_security_group_ingress_rule" "efs_from_app" {
  for_each = local.environments

  security_group_id            = aws_security_group.efs.id
  referenced_security_group_id = aws_security_group.app[each.key].id
  from_port                    = 2049
  to_port                      = 2049
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "app_to_efs" {
  for_each = local.environments

  security_group_id            = aws_security_group.app[each.key].id
  referenced_security_group_id = aws_security_group.efs.id
  from_port                    = 2049
  to_port                      = 2049
  ip_protocol                  = "tcp"
}

# EC2 App Outbound (HTTPS for AWS APIs/ECR/SSM/Groq/Brevo/OAuth, HTTP for OS repos, 27017 for MongoDB Atlas)
resource "aws_vpc_security_group_egress_rule" "app_outbound" {
  for_each = local.app_egress_rules

  security_group_id = aws_security_group.app[each.value.env].id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = each.value.port
  to_port           = each.value.port
  ip_protocol       = "tcp"
}

# SSM interface endpoint access
resource "aws_vpc_security_group_ingress_rule" "ssm_endpoint_from_app" {
  for_each = local.environments

  security_group_id            = aws_security_group.ssm_endpoint.id
  referenced_security_group_id = aws_security_group.app[each.key].id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
}
