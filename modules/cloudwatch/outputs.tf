
output "cpu_alarm_arn" {
  value = aws_cloudwatch_metric_alarm.ecs_cpu.arn
}

output "memory_alarm_arn" {
  value = aws_cloudwatch_metric_alarm.ecs_memory.arn
}

output "alb_unhealthy_alarm_arn" {
  value = aws_cloudwatch_metric_alarm.alb_unhealthy_targets.arn
}
