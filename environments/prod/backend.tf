terraform {
  backend "s3" {
    bucket       = "demo-bucket-vk-18"
    key          = "ecs-platform/prod.tfstate"
    region       = "ap-southeast-2"
    encrypt      = true
    use_lockfile = true
  }
}
