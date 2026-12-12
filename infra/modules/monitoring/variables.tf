variable "project" {
  type = string
}

variable "env" {
  type = string
}

variable "aws_region" {
  type = string
}

variable "log_group_api" {
  description = "Grupo de logs de las tareas (modulo ecs_api)."
  type        = string
}

variable "api_id" {
  type = string
}

variable "cluster_name" {
  type = string
}

variable "service_name" {
  type = string
}

variable "db_instance_id" {
  type = string
}

variable "distribution_id" {
  type = string
}

variable "correo_alertas" {
  description = "Email que recibe las alarmas por SNS. Vacio = sin correos (solo consola)."
  type        = string
  default     = ""
}
