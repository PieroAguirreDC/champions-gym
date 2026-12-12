variable "project" {
  type = string
}

variable "env" {
  type = string
}

variable "limite_por_ip" {
  description = "Peticiones maximas por IP en 5 minutos."
  type        = number
  default     = 2000
}