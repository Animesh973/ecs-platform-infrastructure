data "terraform_remote_state" "shared" {
  backend = "s3"

  config = {
    bucket = "demo-bucket-vk-18"
    key    = "ecs-platform/terraform.tfstate"
    region = var.aws_region
  }
}

module "iam" {
  source                = "../../modules/iam"
  environment           = var.environment
  project_name          = var.project_name
  efs_file_system_arn   = data.terraform_remote_state.shared.outputs.efs_file_system_arn
  efs_access_point_arns = data.terraform_remote_state.shared.outputs.efs_access_point_arns
}

module "alb" {
  source = "../../modules/alb"

  project_name      = var.project_name
  environment       = var.environment
  vpc_id            = data.terraform_remote_state.shared.outputs.vpc_id
  public_subnet_ids = data.terraform_remote_state.shared.outputs.public_subnet_ids
  dev_alb_sg_id     = data.terraform_remote_state.shared.outputs.dev_alb_sg_id
  prod_alb_sg_id    = data.terraform_remote_state.shared.outputs.prod_alb_sg_id
  app_port          = 80
}

module "ec2_asg" {
  source = "../../modules/ec2-asg"

  project_name  = var.project_name
  environment   = var.environment
  aws_region    = var.aws_region
  golden_ami_id = data.terraform_remote_state.shared.outputs.golden_ami_id

  private_subnet_ids = data.terraform_remote_state.shared.outputs.private_subnet_ids

  dev_app_sg_id  = data.terraform_remote_state.shared.outputs.dev_app_sg_id
  prod_app_sg_id = data.terraform_remote_state.shared.outputs.prod_app_sg_id

  instance_profile_names = module.iam.ec2_app_instance_profile_names
  target_group_arns      = module.alb.target_group_arns

  frontend_repository_url = data.terraform_remote_state.shared.outputs.frontend_ecr_repository_url
  backend_repository_url  = data.terraform_remote_state.shared.outputs.backend_ecr_repository_url

  efs_file_system_id   = data.terraform_remote_state.shared.outputs.efs_file_system_id
  efs_access_point_ids = data.terraform_remote_state.shared.outputs.efs_access_point_ids
  patch_group          = data.terraform_remote_state.shared.outputs.patch_group

  instance_types   = { (var.environment) = var.instance_type }
  min_capacity     = { (var.environment) = var.min_capacity }
  desired_capacity = { (var.environment) = var.desired_capacity }
  max_capacity     = { (var.environment) = var.max_capacity }
}

module "autoscaling" {
  source = "../../modules/auto-scaling"

  environment = var.environment
  asg_names   = module.ec2_asg.asg_names
  alb_resource_labels = {
    (var.environment) = "${module.alb.alb_arn_suffixes[var.environment]}/${module.alb.target_group_arn_suffixes[var.environment]}"
  }
  cpu_target = 60
}

module "monitoring" {
  source = "../../modules/cloudwatch"

  project_name            = var.project_name
  aws_region              = var.aws_region
  environment             = var.environment
  sns_topic_arn           = data.terraform_remote_state.shared.outputs.sns_topic_arn
  asg_name                = module.ec2_asg.asg_names[var.environment]
  alb_arn_suffix          = module.alb.alb_arn_suffixes[var.environment]
  target_group_arn_suffix = module.alb.target_group_arn_suffixes[var.environment]
}
