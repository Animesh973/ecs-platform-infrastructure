
aws_region = "ap-southeast-2"

project_name = "veridox"

vpc_cidr = "10.0.0.0/16"

environment = "prod"

availability_zones = [
  "ap-southeast-2a",
  "ap-southeast-2b"
]

public_subnet_cidrs = [
  "10.0.1.0/24",
  "10.0.2.0/24"
]

private_subnet_cidrs = [
  "10.0.11.0/24",
  "10.0.12.0/24"
]
alert_email = "animeshj425@gmail.com"