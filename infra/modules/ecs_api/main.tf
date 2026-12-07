locals {
  name = "${var.project}-${var.env}"

  # Variables del contenedor: las de la BD y las extra que llegan desde app_config.tf.
  # socketTimeout: si la BD deja de responder (cambio al standby), la consulta falla en 15 s
  # y la API responde 503 en vez de quedarse colgada (RNF 13).
  environment = merge({
    SPRING_DATASOURCE_URL                = "jdbc:postgresql://${var.db_address}:${var.db_port}/${var.db_name}?sslmode=require&socketTimeout=15"
    SPRING_DATASOURCE_USERNAME           = var.db_username
    APP_VERSION                          = var.image_tag
    AWS_REGION                           = var.aws_region
    SERVER_SERVLET_SESSION_COOKIE_SECURE = "true" # la cookie de sesion solo viaja por HTTPS (CloudFront)
    LOGGING_STRUCTURED_FORMAT_CONSOLE    = "ecs"  # logs en JSON: se pueden filtrar en CloudWatch
  }, var.environment)

  secrets = merge({
    SPRING_DATASOURCE_PASSWORD = var.db_password_ssm_arn
  }, var.secrets)
}

# ---------- Logs de los contenedores (30 dias, RNF 6) ----------
resource "aws_cloudwatch_log_group" "api" {
  name              = "/ecs/${local.name}-api"
  retention_in_days = var.log_retention_days
}

# ---------- IAM: rol de ejecucion (lo usa ECS) y rol de la tarea (lo usa la app) ----------
data "aws_iam_policy_document" "ecs_tasks_trust" {
  statement {
    actions = ["sts:AssumeRole"]

    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "execution" {
  name               = "${local.name}-ecs-execution"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_trust.json
}

# Bajar la imagen de ECR y escribir logs en CloudWatch.
resource "aws_iam_role_policy_attachment" "execution" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

# Leer SOLO los secretos que usa el contenedor (Parameter Store).
resource "aws_iam_role_policy" "execution_ssm" {
  name = "leer-secretos"
  role = aws_iam_role.execution.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect   = "Allow"
      Action   = ["ssm:GetParameters"]
      Resource = values(local.secrets)
    }]
  })
}

# Rol de la app. Sin permisos aqui: cada modulo le agrega lo suyo (correo.tf agrega SES).
resource "aws_iam_role" "task" {
  name               = "${local.name}-ecs-task"
  assume_role_policy = data.aws_iam_policy_document.ecs_tasks_trust.json
}

# ---------- Cluster ECS (regional: cruza las 2 zonas) ----------
resource "aws_ecs_cluster" "this" {
  name = "${local.name}-cluster"
}

# ---------- Definicion de la tarea: 0,5 vCPU y 1 GB ----------
resource "aws_ecs_task_definition" "api" {
  family                   = "${local.name}-api"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.cpu
  memory                   = var.memory
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  # Las revisiones anteriores quedan activas: el workflow rollback puede volver a ellas (RNF 9).
  skip_destroy = true

  runtime_platform {
    operating_system_family = "LINUX"
    cpu_architecture        = "X86_64" # GitHub Actions construye la imagen en x86
  }

  container_definitions = jsonencode([{
    name      = "api"
    image     = "${var.ecr_repository_url}:${var.image_tag}"
    essential = true

    portMappings = [{
      containerPort = var.app_port
      protocol      = "tcp"
    }]

    environment = [for nombre, valor in local.environment : { name = nombre, value = valor }]
    secrets     = [for nombre, arn in local.secrets : { name = nombre, valueFrom = arn }]

    # liveness no revisa la BD: si RDS cambia al standby, ECS no mata las tareas.
    healthCheck = {
      command     = ["CMD-SHELL", "curl -f http://localhost:${var.app_port}/api/actuator/health/liveness || exit 1"]
      interval    = 30
      timeout     = 5
      retries     = 3
      startPeriod = 90
    }

    stopTimeout = 30

    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = aws_cloudwatch_log_group.api.name
        awslogs-region        = var.aws_region
        awslogs-stream-prefix = "api"
      }
    }
  }])
}

# ---------- Servicio: minimo 2 tareas, una en cada zona ----------
resource "aws_ecs_service" "api" {
  name            = "${local.name}-api"
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.api.arn
  desired_count   = var.desired_count
  launch_type     = "FARGATE"

  # Despliegue sin corte (RNF 2): primero arrancan las nuevas, luego se apagan las viejas.
  deployment_minimum_healthy_percent = 100
  deployment_maximum_percent         = 200

  # Si la version nueva no arranca, ECS vuelve sola a la anterior (RNF 2).
  deployment_circuit_breaker {
    enable   = true
    rollback = true
  }

  # Si cae una zona, ECS reemplaza las tareas y luego las vuelve a repartir (RNF 4).
  availability_zone_rebalancing = "ENABLED"

  network_configuration {
    subnets          = var.app_subnet_ids # privadas 10.0.3.0/24 (1a) y 10.0.4.0/24 (1b)
    security_groups  = [var.sg_api_id]    # solo acepta 8080 desde el ALB
    assign_public_ip = false              # sin IP publica: sale a internet por el NAT Gateway
  }

  # El ALB interno envia trafico solo a las tareas sanas de este target group.
  load_balancer {
    target_group_arn = var.target_group_arn
    container_name   = "api"
    container_port   = var.app_port
  }

  # Spring Boot tarda en arrancar: el ALB espera 90 s antes de revisar la salud de una tarea nueva.
  health_check_grace_period_seconds = 90

  # En la fase 4 el autoescalado maneja el numero de tareas.
  lifecycle {
    ignore_changes = [desired_count]
  }

  depends_on = [
    aws_iam_role_policy_attachment.execution,
    aws_iam_role_policy.execution_ssm,
  ]
}