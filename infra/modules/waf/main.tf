locals {
  name = "${var.project}-${var.env}"
}

resource "aws_wafv2_web_acl" "this" {
  name  = "${local.name}-waf"
  scope = "CLOUDFRONT"

  default_action {
    allow {}
  }

  custom_response_body {
    key          = "demasiadas-solicitudes"
    content      = jsonencode({ mensaje = "Demasiadas solicitudes, intenta en unos segundos" })
    content_type = "APPLICATION_JSON"
  }

  rule {
    name     = "limite-por-ip"
    priority = 1

    action {
      block {
        custom_response {
          response_code            = 429
          custom_response_body_key = "demasiadas-solicitudes"
        }
      }
    }

    statement {
      rate_based_statement {
        limit                 = var.limite_por_ip
        aggregate_key_type    = "IP"
        evaluation_window_sec = 300
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "limite-por-ip"
      sampled_requests_enabled   = true
    }
  }

  rule {
    name     = "aws-reglas-comunes"
    priority = 2

    override_action {
      none {}
    }

    statement {
      managed_rule_group_statement {
        name        = "AWSManagedRulesCommonRuleSet"
        vendor_name = "AWS"
      }
    }

    visibility_config {
      cloudwatch_metrics_enabled = true
      metric_name                = "aws-reglas-comunes"
      sampled_requests_enabled   = true
    }
  }

  visibility_config {
    cloudwatch_metrics_enabled = true
    metric_name                = "${local.name}-waf"
    sampled_requests_enabled   = true
  }
}