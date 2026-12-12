# Fabrizio: autoescalado del servicio ECS (RNF 10 y 11).
module "autoscaling" {
  source = "./modules/autoscaling"

  project      = var.project
  env          = var.env
  cluster_name = module.ecs_api.cluster_name
  service_name = module.ecs_api.service_name
}
