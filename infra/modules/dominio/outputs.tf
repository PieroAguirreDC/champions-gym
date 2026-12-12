output "certificate_arn" {
  value = aws_acm_certificate_validation.web.certificate_arn
}

output "zone_id" {
  value = data.aws_route53_zone.this.zone_id
}