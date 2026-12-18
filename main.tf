module "vpc" {
  source = "./modules/vpc"

  project_name         = var.project_name
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
}

module "security" {
  source       = "./modules/security"
  project_name = var.project_name
  vpc_id       = module.vpc.vpc_id
  app_port     = 80
}

resource "aws_vpc_endpoint" "ssm" {
  vpc_id              = module.vpc.vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.ssm"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  subnet_ids          = module.vpc.private_subnet_ids
  security_group_ids  = [module.security.ssm_endpoint_sg_id]

  tags = {
    Name = "${var.project_name}-ssm-endpoint"
  }
}

resource "aws_vpc_endpoint" "ssm_messages" {
  vpc_id              = module.vpc.vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.ssmmessages"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  subnet_ids          = module.vpc.private_subnet_ids
  security_group_ids  = [module.security.ssm_endpoint_sg_id]

  tags = {
    Name = "${var.project_name}-ssmmessages-endpoint"
  }
}

resource "aws_vpc_endpoint" "ec2_messages" {
  vpc_id              = module.vpc.vpc_id
  service_name        = "com.amazonaws.${var.aws_region}.ec2messages"
  vpc_endpoint_type   = "Interface"
  private_dns_enabled = true
  subnet_ids          = module.vpc.private_subnet_ids
  security_group_ids  = [module.security.ssm_endpoint_sg_id]

  tags = {
    Name = "${var.project_name}-ec2messages-endpoint"
  }
}

module "ecr" {
  source              = "./modules/ecr"
  project_name        = var.project_name
  force_delete_images = var.force_delete_ecr_images
}

module "efs" {
  source = "./modules/efs"

  project_name          = var.project_name
  private_subnet_ids    = module.vpc.private_subnet_ids
  efs_security_group_id = module.security.efs_sg_id
}

module "ami_builder" {
  source = "./modules/ami-builder"

  project_name                   = var.project_name
  aws_region                     = var.aws_region
  vpc_id                         = module.vpc.vpc_id
  subnet_id                      = module.vpc.private_subnet_ids[0]
  ssm_endpoint_security_group_id = module.security.ssm_endpoint_sg_id

  depends_on = [
    module.vpc,
    aws_vpc_endpoint.ssm,
    aws_vpc_endpoint.ssm_messages,
    aws_vpc_endpoint.ec2_messages
  ]
}

module "patch_management" {
  source = "./modules/patch-management"

  project_name = var.project_name
}

module "notifications" {
  source = "./modules/sns"

  project_name = var.project_name
  alert_email  = var.alert_email
}
