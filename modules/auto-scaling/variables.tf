variable "cluster_names" {
  description = "ECS cluster names"
  type        = map(string)
}

variable "service_names" {
  description = "ECS service names"
  type        = map(string)
}

variable "min_capacity" {
  description = "Minimum number of tasks"
  type        = map(number)
  default = {
    dev  = 1
    prod = 2
  }
}

variable "max_capacity" {
  description = "Maximum number of tasks"
  type        = map(number)
  default = {
    dev  = 3
    prod = 5
  }
}

variable "cpu_target" {
  description = "Target average CPU utilization"
  type        = number
  default     = 60
}