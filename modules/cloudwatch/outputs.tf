output "cpu_alarm_arn" {
  value = aws_cloudwatch_metric_alarm.ec2_cpu.arn
}

output "status_check_alarm_arn" {
  value = aws_cloudwatch_metric_alarm.ec2_status_check.arn
}

output "alb_unhealthy_alarm_arn" {
  value = aws_cloudwatch_metric_alarm.alb_unhealthy_targets.arn
}
