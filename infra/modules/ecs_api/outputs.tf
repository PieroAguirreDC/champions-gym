output "cluster_name" {
  value = aws_ecs_cluster.this.name
}

output "service_name" {
  value = aws_ecs_service.api.name
}

output "task_role_name" {
  description = "correo.tf le agrega el permiso de SES."
  value       = aws_iam_role.task.name
}

output "log_group_name" {
  value = aws_cloudwatch_log_group.api.name
}