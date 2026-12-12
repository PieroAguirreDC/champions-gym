data "aws_route53_zone" "this" {
  name         = var.dominio
  private_zone = false
}

resource "aws_acm_certificate" "web" {
  domain_name               = var.dominio
  subject_alternative_names = ["www.${var.dominio}"]
  validation_method         = "DNS"

  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_route53_record" "validacion" {
  for_each = {
    for opcion in aws_acm_certificate.web.domain_validation_options : opcion.domain_name => {
      name   = opcion.resource_record_name
      record = opcion.resource_record_value
      type   = opcion.resource_record_type
    }
  }

  zone_id         = data.aws_route53_zone.this.zone_id
  name            = each.value.name
  type            = each.value.type
  records         = [each.value.record]
  ttl             = 60
  allow_overwrite = true
}

resource "aws_acm_certificate_validation" "web" {
  certificate_arn         = aws_acm_certificate.web.arn
  validation_record_fqdns = [for registro in aws_route53_record.validacion : registro.fqdn]
}