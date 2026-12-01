output "alb_security_group_id" {
  value = aws_security_group.this["alb"].id
}

output "app_security_group_id" {
  value = aws_security_group.this["app"].id
}

output "efs_security_group_id" {
  value = aws_security_group.this["efs"].id
}

output "monitoring_security_group_id" {
  value = aws_security_group.this["monitoring"].id
}

output "app_instance_profile_name" {
  value = aws_iam_instance_profile.app.name
}

output "monitoring_instance_profile_name" {
  value = aws_iam_instance_profile.monitoring.name
}

output "runtime_config_parameter_name" {
  value = "/${var.project_name}/runtime-config"
}

output "image_parameter_name" {
  value = aws_ssm_parameter.image.name
}

output "transfer_bucket_name" {
  value = aws_s3_bucket.ansible_transfer.bucket
}

output "transfer_bucket_arn" {
  value = aws_s3_bucket.ansible_transfer.arn
}
