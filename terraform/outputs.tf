output "application_url" {
  description = "Public HTTP URL for the Drupal site."
  value       = module.compute.application_url
}

output "alb_dns_name" {
  value = module.compute.alb_dns_name
}

output "rds_endpoint" {
  value = module.database.address
}

output "db_instance_identifier" {
  value = module.database.identifier
}

output "rds_master_secret_arn" {
  description = "AWS-managed RDS master credentials secret ARN. Do not output its value."
  value       = module.database.master_user_secret_arn
}

output "ecr_repository_url" {
  value = module.compute.ecr_repository_url
}

output "efs_id" {
  value = module.compute.efs_id
}

output "target_group_arn" {
  value = module.compute.target_group_arn
}

output "app_autoscaling_group_name" {
  value = module.compute.app_autoscaling_group_name
}

output "monitoring_instance_id" {
  value = module.compute.monitoring_instance_id
}

output "github_actions_role_arn" {
  value = module.compute.github_actions_role_arn
}

output "runtime_config_parameter_name" {
  value = module.compute.runtime_config_parameter_name
}

output "image_parameter_name" {
  value = module.compute.image_parameter_name
}

output "ansible_transfer_bucket_name" {
  value = module.compute.transfer_bucket_name
}

output "availability_zones" {
  value = module.networking.availability_zones
}

output "vpc_id" {
  value = module.networking.vpc_id
}

output "db_name" {
  value = var.db_name
}

output "drupal_admin_username" {
  value = var.drupal_admin_username
}

output "log_retention_days" {
  value = var.log_retention_days
}
