locals {
  availability_zones = slice(sort(data.aws_availability_zones.available.names), 0, 2)
  common_tags = {
    Project     = var.project_name
    Environment = var.environment
  }
  ecr_repository_arn        = "arn:aws:ecr:${var.aws_region}:${data.aws_caller_identity.current.account_id}:repository/${var.project_name}/drupal"
  application_log_group_arn = "arn:aws:logs:${var.aws_region}:${data.aws_caller_identity.current.account_id}:log-group:/${var.project_name}/application"
  rds_kms_alias_arn         = "arn:aws:kms:${var.aws_region}:${data.aws_caller_identity.current.account_id}:alias/aws/rds"
}

module "networking" {
  source              = "./modules/networking"
  project_name        = var.project_name
  vpc_cidr            = var.vpc_cidr
  availability_zones  = local.availability_zones
  public_subnet_cidrs = var.public_subnet_cidrs
  app_subnet_cidrs    = var.app_subnet_cidrs
  db_subnet_cidrs     = var.db_subnet_cidrs
  tags                = local.common_tags
}

module "security" {
  source                    = "./modules/security"
  project_name              = var.project_name
  region                    = var.aws_region
  account_id                = data.aws_caller_identity.current.account_id
  vpc_id                    = module.networking.vpc_id
  ecr_repository_arn        = local.ecr_repository_arn
  application_log_group_arn = local.application_log_group_arn
  transfer_bucket_name      = var.ansible_transfer_bucket_name
  initial_image_uri         = "${data.aws_caller_identity.current.account_id}.dkr.ecr.${var.aws_region}.amazonaws.com/${var.project_name}/drupal:bootstrap"
  tags                      = local.common_tags
}

module "database" {
  source                = "./modules/database"
  project_name          = var.project_name
  vpc_id                = module.networking.vpc_id
  subnet_ids            = module.networking.db_subnet_ids
  app_security_group_id = module.security.app_security_group_id
  instance_class        = var.db_instance_class
  allocated_storage     = var.db_allocated_storage
  db_name               = var.db_name
  username              = var.db_username
  kms_key_arn           = local.rds_kms_alias_arn
  tags                  = local.common_tags
}

module "compute" {
  source                           = "./modules/compute"
  project_name                     = var.project_name
  region                           = var.aws_region
  account_id                       = data.aws_caller_identity.current.account_id
  github_repository                = var.github_repository
  github_owner_id                  = var.github_owner_id
  github_repository_id             = var.github_repository_id
  vpc_id                           = module.networking.vpc_id
  public_subnet_ids                = module.networking.public_subnet_ids
  app_subnet_ids                   = module.networking.app_subnet_ids
  ami_id                           = data.aws_ami.ubuntu.id
  instance_type                    = var.ec2_instance_type
  app_max_size                     = var.app_max_size
  log_retention_days               = var.log_retention_days
  alarm_email                      = var.alarm_email
  alb_security_group_id            = module.security.alb_security_group_id
  app_security_group_id            = module.security.app_security_group_id
  monitoring_security_group_id     = module.security.monitoring_security_group_id
  efs_security_group_id            = module.security.efs_security_group_id
  app_instance_profile_name        = module.security.app_instance_profile_name
  monitoring_instance_profile_name = module.security.monitoring_instance_profile_name
  db_identifier                    = module.database.identifier
  db_secret_arn                    = module.database.master_user_secret_arn
  runtime_config_parameter_name    = module.security.runtime_config_parameter_name
  image_parameter_name             = module.security.image_parameter_name
  transfer_bucket_name             = module.security.transfer_bucket_name
  transfer_bucket_arn              = module.security.transfer_bucket_arn
  tags                             = local.common_tags
}
