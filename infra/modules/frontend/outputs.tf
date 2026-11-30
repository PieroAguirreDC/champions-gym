output "cloudfront_domain" {
  value = aws_cloudfront_distribution.this.domain_name
}

output "cloudfront_zone_id" {
  description = "Para el registro alias de Route 53 (fase 4)."
  value       = aws_cloudfront_distribution.this.hosted_zone_id
}

output "distribution_id" {
  value = aws_cloudfront_distribution.this.id
}

output "bucket" {
  value = aws_s3_bucket.web.bucket
}

output "origin_verify_ssm_arn" {
  description = "Secreto X-Origin-Verify; la API lo recibe en la fase 4."
  value       = aws_ssm_parameter.origin_verify.arn
}