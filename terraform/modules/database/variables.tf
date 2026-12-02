variable "project_name" {
  description = "Prefix used to name database resources."
  type        = string
}

variable "vpc_id" {
  description = "VPC containing the database."
  type        = string
}

variable "subnet_ids" {
  description = "Private database subnet IDs spanning two AZs."
  type        = list(string)
}

variable "app_security_group_id" {
  description = "Application security group permitted to connect to MySQL."
  type        = string
}

variable "instance_class" {
  description = "RDS database instance class."
  type        = string
}

variable "allocated_storage" {
  description = "Allocated RDS storage in GiB."
  type        = number
}

variable "db_name" {
  description = "Name of the Drupal database."
  type        = string
}

variable "username" {
  description = "RDS master username; RDS manages the password in Secrets Manager."
  type        = string
}

variable "kms_key_arn" {
  description = "ARN of the KMS key used to encrypt the RDS instance."
  type        = string
}

variable "tags" {
  description = "Common tags applied to resources."
  type        = map(string)
}
