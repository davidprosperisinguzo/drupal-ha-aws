variable "aws_region" {
  type        = string
  description = "AWS region containing the remote state bucket."
  default     = "eu-west-2"
}

variable "state_bucket_name" {
  type        = string
  description = "Globally unique S3 bucket name for encrypted Terraform state."

  validation {
    condition     = length(var.state_bucket_name) >= 3 && length(var.state_bucket_name) <= 63
    error_message = "The S3 bucket name must be 3-63 characters."
  }
}

variable "ansible_transfer_bucket_name" {
  type        = string
  description = "Globally unique S3 bucket name for short-lived Ansible transfers."
}

variable "github_repository" {
  type        = string
  description = "GitHub owner/repository allowed to assume the Terraform provisioning role."

  validation {
    condition     = length(split("/", var.github_repository)) == 2 && alltrue([for part in split("/", var.github_repository) : length(part) > 0])
    error_message = "Set github_repository to owner/repository."
  }
}

variable "github_owner_id" {
  type        = string
  description = "Immutable GitHub owner ID used in the Actions OIDC subject."

  validation {
    condition     = can(regex("^[0-9]+$", var.github_owner_id))
    error_message = "github_owner_id must be a numeric GitHub ID."
  }
}

variable "github_repository_id" {
  type        = string
  description = "Immutable GitHub repository ID used in the Actions OIDC subject."

  validation {
    condition     = can(regex("^[0-9]+$", var.github_repository_id))
    error_message = "github_repository_id must be a numeric GitHub ID."
  }
}

variable "github_oidc_thumbprint" {
  type        = string
  description = "Thumbprint for the GitHub Actions OIDC provider."
  default     = "ab9d0263244dd0326eb67015705a667e79cfe998"
}

variable "drupal_admin_username" {
  type        = string
  description = "Initial Drupal administrator username configured by deployment."
  default     = "site_admin"
}
