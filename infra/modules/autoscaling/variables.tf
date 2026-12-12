variable "project" {
  type = string
}

variable "env" {
  type = string
}

variable "cluster_name" {
  type = string
}

variable "service_name" {
  type = string
}

variable "min_tareas" {
  type    = number
  default = 2
}

variable "max_tareas" {
  type    = number
  default = 10
}
