# Piero: cluster ECS, definicion de la tarea y servicio Fargate.

# Repositorio de imagenes: lo crea infra/bootstrap.
data "aws_ecr_repository" "api" {
  name = "${var.project}-api"
}

module "ecs_api" {
  source = "./modules/ecs_api"

  project            = var.project
  env                = var.env
  aws_region         = var.aws_region
  app_subnet_ids     = module.network.app_subnet_ids
  sg_api_id          = module.network.sg_api_id
  app_port           = local.app_port
  target_group_arn   = module.api_gateway.target_group_arn
  ecr_repository_url = data.aws_ecr_repository.api.repository_url
  image_tag          = var.image_tag

  db_address          = module.database.db_address
  db_port             = module.database.db_port
  db_name             = module.database.db_name
  db_username         = module.database.db_username
  db_password_ssm_arn = module.database.db_password_ssm_arn

  # Lo extra de cada integrante (app_config.tf).
  environment = merge(local.app_env_fabrizio, local.app_env_piero, local.app_env_joaquin)
  secrets     = merge(local.app_secrets_fabrizio, local.app_secrets_piero, local.app_secrets_joaquin)
}

output "ecs_cluster_name" {
  value = module.ecs_api.cluster_name
}

output "ecs_service_name" {
  value = module.ecs_api.service_name
}