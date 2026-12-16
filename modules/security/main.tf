
# Dev ALB Security Group
resource "aws_security_group" "dev_alb" {
  name        = "veridox-dev-alb-sg"
  description = "Allow public traffic to Dev ALB"
  vpc_id      = var.vpc_id

  ingress = []
  egress  = []

  tags = {
    Name        = "veridox-dev-alb-sg"
    Environment = "dev"
  }
}

# Prod ALB Security Group
resource "aws_security_group" "prod_alb" {
  name        = "veridox-prod-alb-sg"
  description = "Allow public traffic to Prod ALB"
  vpc_id      = var.vpc_id

  ingress = []
  egress  = []

  tags = {
    Name        = "veridox-prod-alb-sg"
    Environment = "prod"
  }
}

# Dev ECS Security Group
resource "aws_security_group" "dev_ecs" {
  name        = "veridox-dev-ecs-sg"
  description = "Allow traffic only from Dev ALB"
  vpc_id      = var.vpc_id

  ingress = []
  egress  = []

  tags = {
    Name        = "veridox-dev-ecs-sg"
    Environment = "dev"
  }
}

# Prod ECS Security Group
resource "aws_security_group" "prod_ecs" {
  name        = "veridox-prod-ecs-sg"
  description = "Allow traffic only from Prod ALB"
  vpc_id      = var.vpc_id

  ingress = []
  egress  = []

  tags = {
    Name        = "veridox-prod-ecs-sg"
    Environment = "prod"
  }
}

# SSM interface endpoint security group
resource "aws_security_group" "ssm_endpoint" {
  name        = "veridox-ssm-endpoint-sg"
  description = "Allow ECS tasks to reach the SSM interface endpoint"
  vpc_id      = var.vpc_id

  ingress = []
  egress  = []

  tags = {
    Name = "veridox-ssm-endpoint-sg"
  }
}

# Database Security Group
resource "aws_security_group" "database" {
  name        = "veridox-database-sg"
  description = "Allow database access from ECS tasks"
  vpc_id      = var.vpc_id

  ingress = []
  egress  = []

  tags = {
    Name = "veridox-database-sg"
  }
}

# EFS Security Group
resource "aws_security_group" "efs" {
  name        = "veridox-efs-sg"
  description = "Allow NFS access from ECS tasks"
  vpc_id      = var.vpc_id

  ingress = []
  egress  = []

  tags = {
    Name = "veridox-efs-sg"
  }
}

# Allow HTTP traffic to Dev ALB
resource "aws_vpc_security_group_ingress_rule" "dev_alb_http" {
  for_each = toset(var.public_ingress_cidrs)

  security_group_id = aws_security_group.dev_alb.id
  cidr_ipv4         = each.value
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

# Allow HTTPS traffic to Dev ALB
resource "aws_vpc_security_group_ingress_rule" "dev_alb_https" {
  for_each = toset(var.public_ingress_cidrs)

  security_group_id = aws_security_group.dev_alb.id
  cidr_ipv4         = each.value
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

# Allow HTTP traffic to Prod ALB
resource "aws_vpc_security_group_ingress_rule" "prod_alb_http" {
  for_each = toset(var.public_ingress_cidrs)

  security_group_id = aws_security_group.prod_alb.id
  cidr_ipv4         = each.value
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

# Allow HTTPS traffic to Prod ALB
resource "aws_vpc_security_group_ingress_rule" "prod_alb_https" {
  for_each = toset(var.public_ingress_cidrs)

  security_group_id = aws_security_group.prod_alb.id
  cidr_ipv4         = each.value
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

# Allow Dev ALB to communicate with Dev ECS
resource "aws_vpc_security_group_ingress_rule" "dev_ecs_from_alb" {
  security_group_id            = aws_security_group.dev_ecs.id
  referenced_security_group_id = aws_security_group.dev_alb.id
  from_port                    = var.app_port
  to_port                      = var.app_port
  ip_protocol                  = "tcp"
}

# Allow Prod ALB to communicate with Prod ECS
resource "aws_vpc_security_group_ingress_rule" "prod_ecs_from_alb" {
  security_group_id            = aws_security_group.prod_ecs.id
  referenced_security_group_id = aws_security_group.prod_alb.id
  from_port                    = var.app_port
  to_port                      = var.app_port
  ip_protocol                  = "tcp"
}

# Allow Dev ALB to send traffic to Dev ECS
resource "aws_vpc_security_group_egress_rule" "dev_alb_to_ecs" {
  security_group_id            = aws_security_group.dev_alb.id
  referenced_security_group_id = aws_security_group.dev_ecs.id
  from_port                    = var.app_port
  to_port                      = var.app_port
  ip_protocol                  = "tcp"
}

# Allow Prod ALB to send traffic to Prod ECS
resource "aws_vpc_security_group_egress_rule" "prod_alb_to_ecs" {
  security_group_id            = aws_security_group.prod_alb.id
  referenced_security_group_id = aws_security_group.prod_ecs.id
  from_port                    = var.app_port
  to_port                      = var.app_port
  ip_protocol                  = "tcp"
}

# Allow Dev ECS to reach the database
resource "aws_vpc_security_group_ingress_rule" "database_from_dev" {
  security_group_id            = aws_security_group.database.id
  referenced_security_group_id = aws_security_group.dev_ecs.id
  from_port                    = var.db_port
  to_port                      = var.db_port
  ip_protocol                  = "tcp"
}

# Allow Prod ECS to reach the database
resource "aws_vpc_security_group_ingress_rule" "database_from_prod" {
  security_group_id            = aws_security_group.database.id
  referenced_security_group_id = aws_security_group.prod_ecs.id
  from_port                    = var.db_port
  to_port                      = var.db_port
  ip_protocol                  = "tcp"
}

# Allow Dev ECS to access EFS
resource "aws_vpc_security_group_ingress_rule" "efs_from_dev" {
  security_group_id            = aws_security_group.efs.id
  referenced_security_group_id = aws_security_group.dev_ecs.id
  from_port                    = 2049
  to_port                      = 2049
  ip_protocol                  = "tcp"
}

# Allow Prod ECS to access EFS
resource "aws_vpc_security_group_ingress_rule" "efs_from_prod" {
  security_group_id            = aws_security_group.efs.id
  referenced_security_group_id = aws_security_group.prod_ecs.id
  from_port                    = 2049
  to_port                      = 2049
  ip_protocol                  = "tcp"
}

# Allow ECS outbound HTTPS for AWS services and external APIs
resource "aws_vpc_security_group_egress_rule" "dev_ecs_https" {
  security_group_id = aws_security_group.dev_ecs.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "prod_ecs_https" {
  security_group_id = aws_security_group.prod_ecs.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

# Allow ECS tasks to access the SSM interface endpoint over HTTPS
resource "aws_vpc_security_group_ingress_rule" "ssm_endpoint_from_dev_ecs" {
  security_group_id            = aws_security_group.ssm_endpoint.id
  referenced_security_group_id = aws_security_group.dev_ecs.id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "ssm_endpoint_from_prod_ecs" {
  security_group_id            = aws_security_group.ssm_endpoint.id
  referenced_security_group_id = aws_security_group.prod_ecs.id
  from_port                    = 443
  to_port                      = 443
  ip_protocol                  = "tcp"
}

# Allow ECS outbound traffic to MongoDB Atlas
resource "aws_vpc_security_group_egress_rule" "dev_ecs_mongodb" {
  security_group_id = aws_security_group.dev_ecs.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 27017
  to_port           = 27017
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "prod_ecs_mongodb" {
  security_group_id = aws_security_group.prod_ecs.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 27017
  to_port           = 27017
  ip_protocol       = "tcp"
}

# Allow ECS outbound traffic to the database
resource "aws_vpc_security_group_egress_rule" "dev_ecs_to_database" {
  security_group_id            = aws_security_group.dev_ecs.id
  referenced_security_group_id = aws_security_group.database.id
  from_port                    = var.db_port
  to_port                      = var.db_port
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "prod_ecs_to_database" {
  security_group_id            = aws_security_group.prod_ecs.id
  referenced_security_group_id = aws_security_group.database.id
  from_port                    = var.db_port
  to_port                      = var.db_port
  ip_protocol                  = "tcp"
}

# Allow ECS outbound traffic to EFS
resource "aws_vpc_security_group_egress_rule" "dev_ecs_to_efs" {
  security_group_id            = aws_security_group.dev_ecs.id
  referenced_security_group_id = aws_security_group.efs.id
  from_port                    = 2049
  to_port                      = 2049
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "prod_ecs_to_efs" {
  security_group_id            = aws_security_group.prod_ecs.id
  referenced_security_group_id = aws_security_group.efs.id
  from_port                    = 2049
  to_port                      = 2049
  ip_protocol                  = "tcp"
}

# Allow database instance to reach AWS services for patching
resource "aws_vpc_security_group_egress_rule" "database_https" {
  security_group_id = aws_security_group.database.id
  cidr_ipv4         = "0.0.0.0/0"
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}
