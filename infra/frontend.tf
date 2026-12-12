# S3 (landing) + CloudFront. /* va a S3 y /api/* va a API Gateway.
module "frontend" {
  source = "./modules/frontend"

  project      = var.project
  env          = var.env
  api_endpoint = module.api_gateway.api_endpoint
  web_acl_arn  = module.waf.web_acl_arn
}

locals {
  # URL publica del sistema (la usan pagos y los workflows).
  url_publica = "https://${module.frontend.cloudfront_domain}"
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