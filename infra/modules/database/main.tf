locals {
  name = "${var.project}-${var.env}"
}

resource "random_password" "db" {
  length  = 24
  special = false
}

resource "aws_ssm_parameter" "db_password" {
  name  = "/${var.project}/${var.env}/db/password"
  type  = "SecureString"
  value = random_password.db.result
}

resource "aws_db_subnet_group" "this" {
  name       = "${local.name}-db"
  subnet_ids = var.db_subnet_ids
}

resource "aws_cloudwatch_log_group" "postgresql" {
  name              = "/aws/rds/instance/${local.name}-db/postgresql"
  retention_in_days = var.log_retention_days
}

resource "aws_db_instance" "this" {
  identifier     = "${local.name}-db"
  engine         = "postgres"
  engine_version = var.engine_version
  instance_class = var.instance_class

  allocated_storage = 20
  storage_type      = "gp3"
  storage_encrypted = true

  db_name  = var.db_name
  username = var.db_username
  password = random_password.db.result

  db_subnet_group_name   = aws_db_subnet_group.this.name
  vpc_security_group_ids = [var.sg_db_id]
  publicly_accessible    = false

  multi_az = var.multi_az

  # Respaldo diario a las 3:00 a. m. de Peru 
  backup_retention_period = 7
  backup_window           = "08:00-08:45"
  # Mantenimiento de AWS los domingos de 4:00 a 5:00 a. m. de Peru
  maintenance_window = "sun:09:00-sun:10:00"
  # Parches menores de PostgreSQL 
  auto_minor_version_upgrade = true

  copy_tags_to_snapshot = true

  enabled_cloudwatch_logs_exports = ["postgresql"]

  skip_final_snapshot = true
  deletion_protection = false
  apply_immediately   = true

  depends_on = [aws_cloudwatch_log_group.postgresql]
}