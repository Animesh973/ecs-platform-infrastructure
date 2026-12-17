variable "asg_names" {
  description = "Auto Scaling Group names per environment"
  type        = map(string)
}

variable "environment" {
  description = "Environment managed by this scaling module instance"
  type        = string
}

variable "cpu_target" {
  description = "Target average CPU utilization percentage for EC2 scale-out"
  type        = number
  default     = 60
}

variable "alb_requests_per_target" {
  description = "Optional target ALB request count per EC2 target"
  type        = number
  default     = 500
}

variable "alb_resource_labels" {
  description = "ALB/TargetGroup resource labels (app/<name>/<id>/targetgroup/<name>/<id>) per environment"
  type        = map(string)
}
