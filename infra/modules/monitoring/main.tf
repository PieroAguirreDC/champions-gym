locals {
  name      = "${var.project}-${var.env}"
  namespace = "ChampionsGym"

  # Palabras que la API escribe en sus logs -> metricas (RNF 6).
  eventos = {
    LoginsExitosos     = "LOGIN_OK"
    LoginsFallidos     = "LOGIN_FALLIDO"
    ErroresInesperados = "ERROR_INESPERADO"
    BdNoDisponible     = "BD_NO_DISPONIBLE"
    CorreosFallidos    = "CORREO_FALLIDO"
    PagosAprobados     = "PAGO_APROBADO"
  }

  # Si hay correo_alertas, las alarmas avisan por email (SNS). Si no, solo se ven en la consola.
  acciones = aws_sns_topic.alertas[*].arn

  graficos = [
    { titulo = "API Gateway: peticiones y errores (RNF 8)", region = var.aws_region, stat = "Sum", metricas = [
      ["AWS/ApiGateway", "Count", "ApiId", var.api_id],
      ["AWS/ApiGateway", "4xx", "ApiId", var.api_id],
      ["AWS/ApiGateway", "5xx", "ApiId", var.api_id],
    ] },
    { titulo = "API Gateway: latencia p95 en ms (RNF 14)", region = var.aws_region, stat = "p95", metricas = [
      ["AWS/ApiGateway", "Latency", "ApiId", var.api_id],
    ] },
    { titulo = "Tareas Fargate: CPU y memoria % (RNF 10)", region = var.aws_region, stat = "Average", metricas = [
      ["AWS/ECS", "CPUUtilization", "ClusterName", var.cluster_name, "ServiceName", var.service_name],
      ["AWS/ECS", "MemoryUtilization", "ClusterName", var.cluster_name, "ServiceName", var.service_name],
    ] },
    { titulo = "RDS: CPU % y conexiones (RNF 13)", region = var.aws_region, stat = "Average", metricas = [
      ["AWS/RDS", "CPUUtilization", "DBInstanceIdentifier", var.db_instance_id],
      ["AWS/RDS", "DatabaseConnections", "DBInstanceIdentifier", var.db_instance_id],
    ] },
    { titulo = "API: logins y errores (RNF 6)", region = var.aws_region, stat = "Sum", metricas = [
      [local.namespace, "LoginsExitosos"],
      [local.namespace, "LoginsFallidos"],
      [local.namespace, "ErroresInesperados"],
      [local.namespace, "BdNoDisponible"],
    ] },
    { titulo = "Correos SES y pagos (RNF 3 y 5)", region = var.aws_region, stat = "Sum", metricas = [
      ["AWS/SES", "Send"],
      ["AWS/SES", "Delivery"],
      ["AWS/SES", "Bounce"],
      [local.namespace, "CorreosFallidos"],
      [local.namespace, "PagosAprobados"],
    ] },
    { titulo = "CloudFront: peticiones (RNF 7 y 12)", region = "us-east-1", stat = "Sum", metricas = [
      ["AWS/CloudFront", "Requests", "DistributionId", var.distribution_id, "Region", "Global"],
    ] },
    { titulo = "CloudFront: % de errores 4xx y 5xx", region = "us-east-1", stat = "Average", metricas = [
      ["AWS/CloudFront", "4xxErrorRate", "DistributionId", var.distribution_id, "Region", "Global"],
      ["AWS/CloudFront", "5xxErrorRate", "DistributionId", var.distribution_id, "Region", "Global"],
    ] },
  ]
}

# ---------- Metricas desde los logs de la API ----------
resource "aws_cloudwatch_log_metric_filter" "eventos" {
  for_each = local.eventos

  name           = "${local.name}-${each.key}"
  log_group_name = var.log_group_api
  pattern        = "\"${each.value}\""

  metric_transformation {
    name      = each.key
    namespace = local.namespace
    value     = "1"
  }
}

# ---------- Dashboard: todo en una pantalla ----------
resource "aws_cloudwatch_dashboard" "this" {
  dashboard_name = "${local.name}-monitoreo"

  dashboard_body = jsonencode({
    widgets = [for i, g in local.graficos : {
      type   = "metric"
      x      = (i % 2) * 12
      y      = floor(i / 2) * 6
      width  = 12
      height = 6
      properties = {
        title   = g.titulo
        region  = g.region
        stat    = g.stat
        period  = 60
        view    = "timeSeries"
        metrics = g.metricas
      }
    }]
  })
}

# ---------- Alarmas ----------
resource "aws_cloudwatch_metric_alarm" "api_5xx" {
  alarm_name          = "${local.name}-api-errores-5xx"
  alarm_description   = "La API respondio 10 o mas errores 5xx en 5 minutos (RNF 8)."
  namespace           = "AWS/ApiGateway"
  metric_name         = "5xx"
  dimensions          = { ApiId = var.api_id }
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 10
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.acciones
}

resource "aws_cloudwatch_metric_alarm" "api_latencia" {
  alarm_name          = "${local.name}-api-lenta"
  alarm_description   = "El 5 % mas lento de las peticiones tarda mas de 1,5 s durante 5 minutos (RNF 14)."
  namespace           = "AWS/ApiGateway"
  metric_name         = "Latency"
  dimensions          = { ApiId = var.api_id }
  extended_statistic  = "p95"
  period              = 60
  evaluation_periods  = 5
  threshold           = 1500
  comparison_operator = "GreaterThanThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.acciones
}

resource "aws_cloudwatch_metric_alarm" "rds_cpu" {
  alarm_name          = "${local.name}-rds-cpu-alta"
  alarm_description   = "CPU de RDS sobre 80 % por 10 minutos."
  namespace           = "AWS/RDS"
  metric_name         = "CPUUtilization"
  dimensions          = { DBInstanceIdentifier = var.db_instance_id }
  statistic           = "Average"
  period              = 300
  evaluation_periods  = 2
  threshold           = 80
  comparison_operator = "GreaterThanThreshold"
  alarm_actions       = local.acciones
}

resource "aws_cloudwatch_metric_alarm" "rds_espacio" {
  alarm_name          = "${local.name}-rds-poco-espacio"
  alarm_description   = "Quedan menos de 2 GB libres en RDS."
  namespace           = "AWS/RDS"
  metric_name         = "FreeStorageSpace"
  dimensions          = { DBInstanceIdentifier = var.db_instance_id }
  statistic           = "Minimum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 2147483648
  comparison_operator = "LessThanThreshold"
  alarm_actions       = local.acciones
}

resource "aws_cloudwatch_metric_alarm" "bd_no_disponible" {
  alarm_name          = "${local.name}-bd-no-disponible"
  alarm_description   = "La API no pudo conectarse a RDS (failover o caida, RNF 13)."
  namespace           = local.namespace
  metric_name         = "BdNoDisponible"
  statistic           = "Sum"
  period              = 60
  evaluation_periods  = 1
  threshold           = 1
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.acciones
}

resource "aws_cloudwatch_metric_alarm" "logins_fallidos" {
  alarm_name          = "${local.name}-muchos-logins-fallidos"
  alarm_description   = "20 o mas logins fallidos en 5 minutos: posible ataque."
  namespace           = local.namespace
  metric_name         = "LoginsFallidos"
  statistic           = "Sum"
  period              = 300
  evaluation_periods  = 1
  threshold           = 20
  comparison_operator = "GreaterThanOrEqualToThreshold"
  treat_missing_data  = "notBreaching"
  alarm_actions       = local.acciones
}

# ---------- Aviso por correo (opcional: SNS no esta en el diagrama) ----------
resource "aws_sns_topic" "alertas" {
  count = var.correo_alertas == "" ? 0 : 1
  name  = "${local.name}-alertas"
}

resource "aws_sns_topic_subscription" "correo" {
  count     = var.correo_alertas == "" ? 0 : 1
  topic_arn = aws_sns_topic.alertas[0].arn
  protocol  = "email"
  endpoint  = var.correo_alertas
}

# Eventos de RDS por correo: respaldo, falla, failover (RNF 13 y 15).
resource "aws_db_event_subscription" "rds" {
  count            = var.correo_alertas == "" ? 0 : 1
  name             = "${local.name}-rds-eventos"
  sns_topic        = aws_sns_topic.alertas[0].arn
  source_type      = "db-instance"
  source_ids       = [var.db_instance_id]
  event_categories = ["backup", "failure", "failover"]
}
