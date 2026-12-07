variable "project" {
  type = string
}

variable "env" {
  type = string
}

variable "api_endpoint" {
  description = "URL de API Gateway (output del modulo api_gateway)."
  type        = string
}

variable "web_acl_arn" {
  description = "ARN del WAF (fase 4). null mientras no exista."
  type        = string
  default     = null
}

variable "aliases" {
  description = "Dominio propio, por ejemplo [\"championsgym.pe\"] (fase 4, opcional)."
  type        = list(string)
  default     = []
}

variable "acm_certificate_arn" {
  description = "Certificado ACM en us-east-1 para el dominio propio (fase 4, opcional)."
  type        = string
  default     = null
}