variable "dominio" {
  description = "Dominio registrado (o delegado) en Route 53, por ejemplo championsgym.pe. Vacio = sin dominio."
  type        = string
  default     = ""
}

module "dominio" {
  count  = var.dominio == "" ? 0 : 1
  source = "./modules/dominio"

  providers = {
    aws = aws.us_east_1
  }

  dominio = var.dominio
}

resource "aws_route53_record" "web" {
  for_each = var.dominio == "" ? toset([]) : toset([var.dominio, "www.${var.dominio}"])

  zone_id = module.dominio[0].zone_id
  name    = each.value
  type    = "A"

  alias {
    name                   = module.frontend.cloudfront_domain
    zone_id                = module.frontend.cloudfront_zone_id
    evaluate_target_health = false
  }
}