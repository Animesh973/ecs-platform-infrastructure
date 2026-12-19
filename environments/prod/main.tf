locals {
  stack_name = "${var.project_name}-${var.environment}"
}

module "vpc" {
  source = "../../modules/vpc"

  project_name         = local.stack_name
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
}

module "security" {
  source = "../../modules/security"

  project_name = var.project_name
  environments = [var.environment]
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
    Name = "${local.stack_name}-ssm-endpoint"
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
    Name = "${local.stack_name}-ssmmessages-endpoint"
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
    Name = "${local.stack_name}-ec2messages-endpoint"
  }
}

module "ecr" {
  source       = "../../modules/ecr"
  project_name = local.stack_name
}

module "efs" {
  source = "../../modules/efs"

  project_name          = local.stack_name
  environments          = [var.environment]
  private_subnet_ids    = module.vpc.private_subnet_ids
  efs_security_group_id = module.security.efs_sg_id
}

module "ami_builder" {
  source = "../../modules/ami-builder"

  project_name                   = local.stack_name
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
  source = "../../modules/patch-management"

  project_name = local.stack_name
}

module "notifications" {
  source = "../../modules/sns"

  project_name = local.stack_name
  alert_email  = var.alert_email
}

module "iam" {
  source = "../../modules/iam"

  environment           = var.environment
  project_name          = var.project_name
  efs_file_system_arn   = module.efs.file_system_arn
  efs_access_point_arns = module.efs.access_point_arns
}

module "alb" {
  source = "../../modules/alb"

  project_name      = var.project_name
  environment       = var.environment
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  alb_sg_id         = module.security.alb_sg_ids[var.environment]
  app_port          = 80
}

module "ec2_asg" {
  source = "../../modules/ec2-asg"

  project_name  = var.project_name
  environment   = var.environment
  aws_region    = var.aws_region
  golden_ami_id = module.ami_builder.golden_ami_id

  private_subnet_ids      = module.vpc.private_subnet_ids
  app_security_group_id   = module.security.app_sg_ids[var.environment]
  instance_profile_names  = module.iam.ec2_app_instance_profile_names
  target_group_arns       = module.alb.target_group_arns
  frontend_repository_url = module.ecr.frontend_repository_url
  backend_repository_url  = module.ecr.backend_repository_url
  efs_file_system_id      = module.efs.file_system_id
  efs_access_point_ids    = module.efs.access_point_ids
  patch_group             = module.patch_management.patch_group

  instance_types   = { (var.environment) = var.instance_type }
  min_capacity     = { (var.environment) = var.min_capacity }
  desired_capacity = { (var.environment) = var.desired_capacity }
  max_capacity     = { (var.environment) = var.max_capacity }
}

# Keep CPU/request-based scaling disabled; unhealthy-target failover is handled by monitoring.
# module "autoscaling" {
#   source = "../../modules/auto-scaling"
#
#   environment = var.environment
#   asg_names   = module.ec2_asg.asg_names
#   alb_resource_labels = {
#     (var.environment) = "${module.alb.alb_arn_suffixes[var.environment]}/${module.alb.target_group_arn_suffixes[var.environment]}"
#   }
#   cpu_target = 60
# }

module "monitoring" {
  source = "../../modules/cloudwatch"

  project_name            = var.project_name
  aws_region              = var.aws_region
  environment             = var.environment
  sns_topic_arn           = module.notifications.topic_arn
  asg_name                = module.ec2_asg.asg_names[var.environment]
  alb_arn_suffix          = module.alb.alb_arn_suffixes[var.environment]
  target_group_arn_suffix = module.alb.target_group_arn_suffixes[var.environment]
}
