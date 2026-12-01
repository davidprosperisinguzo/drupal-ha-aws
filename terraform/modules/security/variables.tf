variable "project_name" {
  description = "Prefix used to name security resources."
  type        = string
}

variable "region" {
  description = "AWS region for IAM and Systems Manager ARNs."
  type        = string
}

variable "account_id" {
  description = "AWS account ID used to construct scoped ARNs."
  type        = string
}

variable "vpc_id" {
  description = "VPC protected by the security groups."
  type        = string
}

variable "ecr_repository_arn" {
  description = "ECR repository that app instances may pull from."
  type        = string
}

variable "application_log_group_arn" {
  description = "Application CloudWatch log group allowed for app logs."
  type        = string
}

variable "transfer_bucket_name" {
  description = "Private S3 bucket used by Ansible over Systems Manager."
  type        = string
}

variable "initial_image_uri" {
  description = "Bootstrap image URI stored before the first deployment."
  type        = string
}

variable "tags" {
  description = "Common tags applied to resources."
  type        = map(string)
}
