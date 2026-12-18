aws_region    = "ap-southeast-2"
project_name  = "veridox"
environment   = "prod"
vpc_cidr      = "10.20.0.0/16"
instance_type = "c7i-flex.large"

public_subnet_cidrs = [
  "10.20.1.0/24",
  "10.20.2.0/24"
]

private_subnet_cidrs = [
  "10.20.11.0/24",
  "10.20.12.0/24"
]

min_capacity     = 2
desired_capacity = 2
max_capacity     = 5
