variable "aws_region" {
  description = "AWS region for all resources."
  type        = string
  default     = "eu-west-2"
}

variable "project_name" {
  description = "Stable project prefix used for tags and resource names."
  type        = string
  default     = "drupal-ha-aws"
}

variable "environment" {
  description = "Deployment environment tag."
  type        = string
  default     = "assignment"
}

variable "vpc_cidr" {
  description = "CIDR range for the project VPC."
  type        = string
  default     = "10.40.0.0/16"
}

variable "public_subnet_cidrs" {
  description = "Public subnet CIDRs, one per selected Availability Zone."
  type        = list(string)
  default     = ["10.40.1.0/24", "10.40.2.0/24"]
  validation {
    condition     = length(var.public_subnet_cidrs) == 2
    error_message = "Provide exactly two public subnet CIDRs for the two-AZ design."
  }
}

variable "app_subnet_cidrs" {
  description = "Private application subnet CIDRs, one per selected Availability Zone."
  type        = list(string)
  default     = ["10.40.11.0/24", "10.40.12.0/24"]
  validation {
    condition     = length(var.app_subnet_cidrs) == 2
    error_message = "Provide exactly two application subnet CIDRs for the two-AZ design."
  }
}

variable "db_subnet_cidrs" {
  description = "Private database subnet CIDRs, one per selected Availability Zone."
  type        = list(string)
  default     = ["10.40.21.0/24", "10.40.22.0/24"]
  validation {
    condition     = length(var.db_subnet_cidrs) == 2
    error_message = "Provide exactly two database subnet CIDRs for the two-AZ design."
  }
}

variable "ec2_instance_type" {
  description = "EC2 instance type used consistently for every project EC2 instance."
  type        = string
  default     = "t3.micro"
  validation {
    condition     = var.ec2_instance_type == "t3.micro"
    error_message = "All EC2 instances in this assignment must use t3.micro."
  }
}

variable "app_max_size" {
  description = "Maximum application Auto Scaling Group size."
  type        = number
  default     = 3
  validation {
    condition     = var.app_max_size >= 2 && var.app_max_size <= 4
    error_message = "Set app_max_size between 2 and 4 for this demonstration."
  }
}

variable "db_instance_class" {
  description = "Single-AZ RDS instance class; verify account Free Tier eligibility."
  type        = string
  default     = "db.t3.micro"
}

variable "db_allocated_storage" {
  description = "Initial RDS storage in GiB."
  type        = number
  default     = 20
}

variable "db_name" {
  description = "Drupal database name."
  type        = string
  default     = "drupal"
}

variable "db_username" {
  description = "RDS master username; RDS generates and stores its password in Secrets Manager."
  type        = string
  default     = "drupal_admin"
}

variable "drupal_admin_username" {
  description = "Initial Drupal administrator name."
  type        = string
  default     = "site_admin"
}

variable "drupal_admin_email" {
  description = "Initial Drupal administrator email address."
  type        = string
  default     = "admin@example.invalid"
}

variable "github_repository" {
  description = "GitHub owner/repository permitted to deploy using OIDC."
  type        = string
  default     = "davidprosperisinguzo/drupal-ha-aws"

  validation {
    condition     = length(split("/", var.github_repository)) == 2 && alltrue([for part in split("/", var.github_repository) : length(part) > 0])
    error_message = "Set github_repository to owner/repository."
  }
}

variable "github_owner_id" {
  description = "Immutable GitHub owner ID used in the Actions OIDC subject."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+$", var.github_owner_id))
    error_message = "github_owner_id must be a numeric GitHub ID."
  }
}

variable "github_repository_id" {
  description = "Immutable GitHub repository ID used in the Actions OIDC subject."
  type        = string

  validation {
    condition     = can(regex("^[0-9]+$", var.github_repository_id))
    error_message = "github_repository_id must be a numeric GitHub ID."
  }
}

variable "ansible_transfer_bucket_name" {
  description = "Globally unique private S3 bucket for temporary Ansible SSM file transfers."
  type        = string
}

variable "log_retention_days" {
  description = "CloudWatch log retention in days."
  type        = number
  default     = 3
  validation {
    condition     = contains([1, 3, 5, 7, 14], var.log_retention_days)
    error_message = "Use a short supported retention period: 1, 3, 5, 7, or 14 days."
  }
}

variable "alarm_email" {
  description = "Optional email subscription for CloudWatch alarm notifications; confirm the AWS SNS email."
  type        = string
  default     = ""
}
