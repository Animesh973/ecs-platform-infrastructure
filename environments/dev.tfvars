aws_region    = "ap-southeast-2"
project_name  = "veridox"
environment   = "dev"
vpc_cidr      = "10.10.0.0/16"
instance_type = "t3.small"

public_subnet_cidrs = [
  "10.10.1.0/24",
  "10.10.2.0/24"
]

private_subnet_cidrs = [
  "10.10.11.0/24",
  "10.10.12.0/24"
]

min_capacity     = 2
desired_capacity = 2
max_capacity     = 3
