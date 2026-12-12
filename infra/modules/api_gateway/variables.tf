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
  description = "Dias que se guardan los logs de acceso (RNF 6)."
  type        = number
  default     = 30
}

variable "limite_por_segundo" {
  description = "Peticiones por segundo que acepta la API (RNF 18)."
  type        = number
  default     = 500
}

variable "rafaga_maxima" {
  description = "Peticiones de golpe que acepta antes de responder 429."
  type        = number
  default     = 500
}