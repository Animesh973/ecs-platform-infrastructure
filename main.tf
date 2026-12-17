module "vpc" {
  source = "./modules/vpc"

  project_name         = var.project_name
  vpc_cidr             = var.vpc_cidr
  availability_zones   = var.availability_zones
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
}

module "security" {
  source   = "./modules/security"
  vpc_id   = module.vpc.vpc_id
  app_port = 80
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

module "ecr" {
  source       = "./modules/ecr"
  project_name = var.project_name
}

module "efs" {
  source = "./modules/efs"

  project_name          = var.project_name
  private_subnet_ids    = module.vpc.private_subnet_ids
  efs_security_group_id = module.security.efs_sg_id
}

module "iam" {
  source = "./modules/iam"

  project_name = var.project_name

  efs_file_system_arn   = module.efs.file_system_arn
  efs_access_point_arns = module.efs.access_point_arns
}

module "alb" {
  source = "./modules/alb"

  project_name      = var.project_name
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  dev_alb_sg_id     = module.security.dev_alb_sg_id
  prod_alb_sg_id    = module.security.prod_alb_sg_id
  app_port          = 80
}

module "ami_builder" {
  source = "./modules/ami-builder"

  project_name                   = var.project_name
  aws_region                     = var.aws_region
  vpc_id                         = module.vpc.vpc_id
  subnet_id                      = module.vpc.private_subnet_ids[0]
  ssm_endpoint_security_group_id = module.security.ssm_endpoint_sg_id

  depends_on = [module.vpc, aws_vpc_endpoint.ssm]
}

module "patch_management" {
  source = "./modules/patch-management"

  project_name = var.project_name
}

module "ec2_asg" {
  source = "./modules/ec2-asg"

  project_name  = var.project_name
  aws_region    = var.aws_region
  golden_ami_id = module.ami_builder.golden_ami_id

  private_subnet_ids = module.vpc.private_subnet_ids

  dev_app_sg_id  = module.security.dev_app_sg_id
  prod_app_sg_id = module.security.prod_app_sg_id

  instance_profile_names = module.iam.ec2_app_instance_profile_names
  target_group_arns      = module.alb.target_group_arns

  frontend_repository_url = module.ecr.frontend_repository_url
  backend_repository_url  = module.ecr.backend_repository_url

  efs_file_system_id   = module.efs.file_system_id
  efs_access_point_ids = module.efs.access_point_ids

  patch_group = module.patch_management.patch_group

  min_capacity = {
    dev  = 1
    prod = 1
  }

  desired_capacity = {
    dev  = 1
    prod = 1
  }

  max_capacity = {
    dev  = 3
    prod = 5
  }
}

locals {
  monitoring_environments = toset(["dev", "prod"])
  alb_resource_labels = {
    for env in local.monitoring_environments :
    env => "${module.alb.alb_arn_suffixes[env]}/${module.alb.target_group_arn_suffixes[env]}"
  }
}

module "autoscaling" {
  source = "./modules/auto-scaling"

  asg_names           = module.ec2_asg.asg_names
  alb_resource_labels = local.alb_resource_labels
  cpu_target          = 60
}

module "notifications" {
  source = "./modules/sns"

  project_name = var.project_name
  alert_email  = var.alert_email
}

module "monitoring" {
  source   = "./modules/cloudwatch"
  for_each = local.monitoring_environments

  project_name            = var.project_name
  aws_region              = var.aws_region
  environment             = each.key
  sns_topic_arn           = module.notifications.topic_arn
  asg_name                = module.ec2_asg.asg_names[each.key]
  alb_arn_suffix          = module.alb.alb_arn_suffixes[each.key]
  target_group_arn_suffix = module.alb.target_group_arn_suffixes[each.key]
}
