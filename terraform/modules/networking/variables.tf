variable "project_name" {
  description = "Prefix used to name network resources."
  type        = string
}

variable "vpc_cidr" {
  description = "IPv4 CIDR range for the project VPC."
  type        = string
}

variable "availability_zones" {
  description = "Two Availability Zones used by the subnets."
  type        = list(string)
}

variable "public_subnet_cidrs" {
  description = "CIDR ranges for the public ALB subnets."
  type        = list(string)
}

variable "app_subnet_cidrs" {
  description = "CIDR ranges for private application subnets."
  type        = list(string)
}

variable "db_subnet_cidrs" {
  description = "CIDR ranges for isolated database subnets."
  type        = list(string)
}

variable "tags" {
  description = "Common tags applied to resources."
  type        = map(string)
}
