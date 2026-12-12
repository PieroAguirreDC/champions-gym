# Fabrizio: monitoreo con CloudWatch (dashboard, metricas desde los logs y alarmas).
variable "correo_alertas" {
  description = "Opcional: email para recibir las alarmas (crea SNS, que no esta en el diagrama)."
  type        = string
  default     = ""
}

module "monitoring" {
  source = "./modules/monitoring"

  project         = var.project
  env             = var.env
  aws_region      = var.aws_region
  log_group_api   = module.ecs_api.log_group_name
  api_id          = module.api_gateway.api_id
  cluster_name    = module.ecs_api.cluster_name
  service_name    = module.ecs_api.service_name
  db_instance_id  = module.database.db_instance_id
  distribution_id = module.frontend.distribution_id
  correo_alertas  = var.correo_alertas
}

output "dashboard_url" {
  value = "https://${var.aws_region}.console.aws.amazon.com/cloudwatch/home?region=${var.aws_region}#dashboards/dashboard/${module.monitoring.dashboard_name}"
}
