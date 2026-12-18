variable "project_name" {
  description = "Name of the project"
  type        = string
}
variable "image_tag_mutability" {
  description = "Whether to allow image tag mutability in ECR"
  type        = string
  default     = "MUTABLE"
}

variable "force_delete_images" {
  description = "Allow repository deletion when it still contains images"
  type        = bool
  default     = false
}