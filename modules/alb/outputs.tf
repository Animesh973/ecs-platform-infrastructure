
output "alb_dns_names" {
  value = {
    for environment, alb in aws_lb.app :
    environment => alb.dns_name
  }
}

output "alb_arns" {
  value = {
    for environment, alb in aws_lb.app :
    environment => alb.arn
  }
}

output "target_group_arns" {
  value = {
    for environment, target_group in aws_lb_target_group.app :
    environment => target_group.arn
  }
}


output "target_group_arn_suffixes" {
  value = {
    for environment, target_group in aws_lb_target_group.app :
    environment => target_group.arn_suffix
  }
}

output "alb_arn_suffixes" {
  value = {
    for environment, alb in aws_lb.app :
    environment => alb.arn_suffix
  }
}
