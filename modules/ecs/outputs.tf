
output "cluster_names" {
  value = {
    for environment, cluster in aws_ecs_cluster.app :
    environment => cluster.name
  }
}

output "service_names" {
  value = {
    for environment, service in aws_ecs_service.app :
    environment => service.name
  }
}

output "task_definition_arns" {
  value = {
    for environment, task in aws_ecs_task_definition.app :
    environment => task.arn
  }
}
