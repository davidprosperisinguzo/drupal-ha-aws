variable "project_name" {
  description = "Prefix used to name compute and application resources."
  type        = string
}

variable "region" {
  description = "AWS region for user data and IAM ARNs."
  type        = string
}

variable "account_id" {
  description = "AWS account ID used to construct IAM ARNs."
  type        = string
}

variable "github_repository" {
  description = "Repository permitted to assume the deployment role."
  type        = string
}

variable "github_owner_id" {
  description = "Immutable GitHub owner ID used in the Actions OIDC subject."
  type        = string
}

variable "github_repository_id" {
  description = "Immutable GitHub repository ID used in the Actions OIDC subject."
  type        = string
}

variable "vpc_id" {
  description = "VPC hosting the application and load balancer."
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs for the ALB."
  type        = list(string)
}

variable "app_subnet_ids" {
  description = "Private subnet IDs for the application and monitoring hosts."
  type        = list(string)
}

variable "ami_id" {
  description = "Ubuntu AMI ID used by EC2 instances."
  type        = string
}

variable "instance_type" {
  description = "EC2 instance type used by every project instance."
  type        = string
}

variable "app_max_size" {
  description = "Maximum application Auto Scaling Group size."
  type        = number
}

variable "log_retention_days" {
  description = "CloudWatch log retention period."
  type        = number
}

variable "alarm_email" {
  description = "Optional email receiving CloudWatch alarms."
  type        = string
}

variable "alb_security_group_id" {
  description = "Security group attached to the public ALB."
  type        = string
}

variable "app_security_group_id" {
  description = "Security group attached to Drupal application hosts."
  type        = string
}

variable "monitoring_security_group_id" {
  description = "Security group attached to the monitoring host."
  type        = string
}

variable "efs_security_group_id" {
  description = "Security group attached to EFS mount targets."
  type        = string
}

variable "app_instance_profile_name" {
  description = "Instance profile for application hosts."
  type        = string
}

variable "monitoring_instance_profile_name" {
  description = "Instance profile for the monitoring host."
  type        = string
}

variable "db_identifier" {
  description = "RDS identifier used by monitoring alarms."
  type        = string
}

variable "db_secret_arn" {
  description = "RDS-managed credentials secret granted to the deployment role."
  type        = string
}

variable "runtime_config_parameter_name" {
  description = "SSM runtime configuration parameter name."
  type        = string
}

variable "image_parameter_name" {
  description = "SSM image parameter name."
  type        = string
}

variable "transfer_bucket_name" {
  description = "Ansible transfer bucket name."
  type        = string
}

variable "transfer_bucket_arn" {
  description = "Ansible transfer bucket ARN."
  type        = string
}

variable "tags" {
  description = "Common project and environment tags applied to resources."
  type        = map(string)
}
