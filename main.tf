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
  app_port = 8081
  db_port  = 3306
}

module "ecr" {
  source       = "./modules/ecr"
  project_name = var.project_name
}

module "iam" {
  source       = "./modules/iam"
  project_name = var.project_name
}
module "alb" {
  source = "./modules/alb"

  project_name      = var.project_name
  vpc_id            = module.vpc.vpc_id
  public_subnet_ids = module.vpc.public_subnet_ids
  dev_alb_sg_id     = module.security.dev_alb_sg_id
  prod_alb_sg_id    = module.security.prod_alb_sg_id
  app_port          = 8081
}

module "ecs" {
  source = "./modules/ecs"

  project_name = var.project_name
  aws_region   = var.aws_region

  private_subnet_ids = module.vpc.private_subnet_ids

  dev_ecs_sg_id  = module.security.dev_ecs_sg_id
  prod_ecs_sg_id = module.security.prod_ecs_sg_id

  repository_url = module.ecr.repository_url

  execution_role_arns = module.iam.execution_role_arns
  task_role_arns      = module.iam.task_role_arns

  target_group_arns = module.alb.target_group_arns

  app_port = 8081
}
module "autoscaling" {
  source = "./modules/auto-scaling"

  cluster_names = module.ecs.cluster_names
  service_names = module.ecs.service_names

  min_capacity = {
    dev  = 1
    prod = 2
  }

  max_capacity = {
    dev  = 3
    prod = 5
  }

  cpu_target = 60
}

locals {
  monitoring_environments = toset(["dev", "prod"])
}

module "monitoring" {
  source   = "./modules/cloudwatch"
  for_each = local.monitoring_environments

  project_name  = var.project_name
  environment   = each.key
  sns_topic_arn = module.notifications.topic_arn
  cluster_name  = module.ecs.cluster_names[each.key]
  service_name  = module.ecs.service_names[each.key]

  alb_arn_suffix = element(
    split(":", module.alb.alb_arns[each.key]),
    5
  )

  target_group_arn_suffix = element(
    split(":", module.alb.target_group_arns[each.key]),
    5
  )
}
module "notifications" {
  source = "./modules/sns"

  project_name = var.project_name
  alert_email  = var.alert_email
}