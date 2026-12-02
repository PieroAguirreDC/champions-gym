variable "project" {
  type = string
}

variable "env" {
  type = string
}

variable "vpc_id" {
  type = string
}

variable "app_subnet_ids" {
  type = list(string)
}

variable "sg_vpclink_id" {
  type = string
}

variable "sg_alb_id" {
  type = string
}

variable "app_port" {
  type = number
}

variable "log_retention_days" {
  description = "Dias que se guardan los logs de acceso (RNF 6)"
  type        = number
  default     = 30
}