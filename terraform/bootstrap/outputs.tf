output "state_bucket_name" {
  value = aws_s3_bucket.state.bucket
}

output "aws_region" {
  value = var.aws_region
}

output "terraform_init_command" {
  value = "terraform init -backend-config='bucket=${aws_s3_bucket.state.bucket}' -backend-config='region=${var.aws_region}'"
}

output "ansible_transfer_bucket_name" {
  value = var.ansible_transfer_bucket_name
}

output "github_repository" {
  value = var.github_repository
}

output "github_terraform_role_arn" {
  value = aws_iam_role.terraform.arn
}

output "github_oidc_provider_arn" {
  value = aws_iam_openid_connect_provider.github.arn
}

output "drupal_admin_username" {
  value = var.drupal_admin_username
}
