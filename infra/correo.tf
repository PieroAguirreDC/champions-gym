variable "correo_remitente" {
  description = "Email verificado en SES desde el que salen los correos."
  type        = string

  validation {
    condition     = can(regex("^[^@ ]+@[^@ ]+$", var.correo_remitente))
    error_message = "correo_remitente debe ser un email."
  }
}

resource "aws_iam_role_policy" "ses_enviar" {
  name = "enviar-correos-ses"
  role = module.ecs_api.task_role_name

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["ses:SendEmail"]
      Resource = "arn:aws:ses:${var.aws_region}:${local.account_id}:identity/*"
    }]
  })
}