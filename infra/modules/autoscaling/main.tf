locals {
  name = "${var.project}-${var.env}"
}

# Entre 2 y 10 tareas (RNF 11). Nunca menos de 2: una por zona.
resource "aws_appautoscaling_target" "ecs" {
  service_namespace  = "ecs"
  resource_id        = "service/${var.cluster_name}/${var.service_name}"
  scalable_dimension = "ecs:service:DesiredCount"
  min_capacity       = var.min_tareas
  max_capacity       = var.max_tareas
}

# ---------- Subir: CPU > 70 % durante 5 minutos (RNF 10) ----------
resource "aws_appautoscaling_policy" "subir" {
  name               = "${local.name}-subir-tareas"
  policy_type        = "StepScaling"
  service_namespace  = aws_appautoscaling_target.ecs.service_namespace
  resource_id        = aws_appautoscaling_target.ecs.resource_id
  scalable_dimension = aws_appautoscaling_target.ecs.scalable_dimension

  step_scaling_policy_configuration {
    adjustment_type         = "ChangeInCapacity"
    cooldown                = 60
    metric_aggregation_type = "Average"

    # Entre 70 % y 85 %: +1 tarea.
    step_adjustment {
      metric_interval_lower_bound = 0
      metric_interval_upper_bound = 15
      scaling_adjustment          = 1
    }

    # 85 % o mas: +2 tareas.
    step_adjustment {
      metric_interval_lower_bound = 15
      scaling_adjustment          = 2
    }
  }
}

resource "aws_cloudwatch_metric_alarm" "cpu_alta" {
  alarm_name          = "${local.name}-cpu-alta"
  alarm_description   = "CPU promedio de las tareas sobre 70 % durante 5 minutos: se agregan tareas."
  namespace           = "AWS/ECS"
  metric_name         = "CPUUtilization"
  dimensions          = { ClusterName = var.cluster_name, ServiceName = var.service_name }
  statistic           = "Average"
  period              = 60
  evaluation_periods  = 5
  threshold           = 70
  comparison_operator = "GreaterThanThreshold"
  alarm_actions       = [aws_appautoscaling_policy.subir.arn]
}

# ---------- Bajar: CPU < 40 % durante 15 minutos (sin bajar de 2) ----------
resource "aws_appautoscaling_policy" "bajar" {
  name               = "${local.name}-bajar-tareas"
  policy_type        = "StepScaling"
  service_namespace  = aws_appautoscaling_target.ecs.service_namespace
  resource_id        = aws_appautoscaling_target.ecs.resource_id
  scalable_dimension = aws_appautoscaling_target.ecs.scalable_dimension

  step_scaling_policy_configuration {
    adjustment_type         = "ChangeInCapacity"
    cooldown                = 300
    metric_aggregation_type = "Average"

    step_adjustment {
      metric_interval_upper_bound = 0
      scaling_adjustment          = -1
    }
  }
}

resource "aws_cloudwatch_metric_alarm" "cpu_baja" {
  alarm_name          = "${local.name}-cpu-baja"
  alarm_description   = "CPU promedio bajo 40 % durante 15 minutos: se quita una tarea."
  namespace           = "AWS/ECS"
  metric_name         = "CPUUtilization"
  dimensions          = { ClusterName = var.cluster_name, ServiceName = var.service_name }
  statistic           = "Average"
  period              = 60
  evaluation_periods  = 15
  threshold           = 40
  comparison_operator = "LessThanThreshold"
  alarm_actions       = [aws_appautoscaling_policy.bajar.arn]
}
