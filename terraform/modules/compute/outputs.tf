output "application_url" {
  value = "http://${aws_lb.this.dns_name}"
}

output "alb_dns_name" {
  value = aws_lb.this.dns_name
}

output "target_group_arn" {
  value = aws_lb_target_group.app.arn
}

output "app_autoscaling_group_name" {
  value = aws_autoscaling_group.app.name
}

output "monitoring_instance_id" {
  value = aws_instance.monitoring.id
}

output "github_actions_role_arn" {
  value = aws_iam_role.github_actions.arn
}

output "ecr_repository_url" {
  value = aws_ecr_repository.drupal.repository_url
}

output "efs_id" {
  value = aws_efs_file_system.uploads.id
}

output "application_log_group_name" {
  value = aws_cloudwatch_log_group.application.name
}

output "monitoring_log_group_name" {
  value = aws_cloudwatch_log_group.monitoring.name
}

output "runtime_config_parameter_name" {
  value = var.runtime_config_parameter_name
}

output "image_parameter_name" {
  value = var.image_parameter_name
}

output "transfer_bucket_name" {
  value = var.transfer_bucket_name
}
