variable "project" {
  type = string
}

variable "env" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "app_subnet_ids" {
  type = list(string)
}

variable "sg_api_id" {
  type = string
}

variable "app_port" {
  type = number
}

variable "target_group_arn" {
  description = "Target group del ALB interno (modulo api_gateway) donde se registran las tareas."
  type        = string
}

variable "ecr_repository_url" {
  type = string
}

variable "image_tag" {
  type = string
}

variable "cpu" {
  description = "512 = 0,5 vCPU por tarea."
  type        = number
  default     = 512
}

variable "memory" {
  description = "1024 = 1 GB por tarea."
  type        = number
  default     = 1024
}

variable "desired_count" {
  description = "Tareas al crear el servicio: 2, una por zona."
  type        = number
  default     = 2
}

variable "db_address" {
  type = string
}

variable "db_port" {
  type = number
}

variable "db_name" {
  type = string
}

variable "db_username" {
  type = string
}

variable "db_password_ssm_arn" {
  type = string
}

variable "environment" {
  description = "Variables extra del contenedor (app_config.tf)."
  type        = map(string)
  default     = {}
}

variable "secrets" {
  description = "Secretos extra: NOMBRE = ARN del parametro en SSM (app_config.tf)."
  type        = map(string)
  default     = {}
}

variable "log_retention_days" {
  type    = number
  default = 30
}