# Fabrizio: S3 (landing) + CloudFront. /* va a S3 y /api/* va a API Gateway.
module "frontend" {
  source = "./modules/frontend"

  project      = var.project
  env          = var.env
  api_endpoint = module.api_gateway.api_endpoint

  # Fase 4: WAF de Joaquin (waf.tf) y dominio propio opcional (dominio.tf).
  web_acl_arn         = module.waf.web_acl_arn
  aliases             = var.dominio == "" ? [] : [var.dominio, "www.${var.dominio}"]
  acm_certificate_arn = one(module.dominio[*].certificate_arn)
}

locals {
  # URL publica del sistema (la usan pagos y los workflows).
  url_publica = var.dominio == "" ? "https://${module.frontend.cloudfront_domain}" : "https://${var.dominio}"
}

output "cloudfront_url" {
  description = "URL publica del sistema."
  value       = local.url_publica
}

output "frontend_bucket" {
  value = module.frontend.bucket
}

output "cloudfront_distribution_id" {
  value = module.frontend.distribution_id
}
