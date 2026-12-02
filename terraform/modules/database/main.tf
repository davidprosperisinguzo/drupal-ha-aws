data "aws_kms_key" "rds" {
  key_id = "alias/aws/rds"
}

data "aws_kms_key" "secretsmanager" {
  key_id = "alias/aws/secretsmanager"
}

resource "aws_security_group" "database" {
  name        = "${var.project_name}-database"
  description = "MySQL access from Drupal application hosts only"
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = "${var.project_name}-database" })
}

resource "aws_vpc_security_group_ingress_rule" "mysql_from_app" {
  security_group_id            = aws_security_group.database.id
  description                  = "MySQL from Drupal application hosts"
  from_port                    = 3306
  to_port                      = 3306
  ip_protocol                  = "tcp"
  referenced_security_group_id = var.app_security_group_id
}

resource "aws_vpc_security_group_egress_rule" "database" {
  security_group_id = aws_security_group.database.id
  description       = "Outbound traffic"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_db_subnet_group" "this" {
  name       = "${var.project_name}-db"
  subnet_ids = var.subnet_ids
  tags       = merge(var.tags, { Name = "${var.project_name}-db" })
}

resource "aws_db_instance" "this" {
  identifier                    = "${var.project_name}-db"
  engine                        = "mysql"
  engine_version                = "8.0.46"
  instance_class                = var.instance_class
  allocated_storage             = var.allocated_storage
  db_name                       = var.db_name
  username                      = var.username
  manage_master_user_password   = true
  port                          = 3306
  db_subnet_group_name          = aws_db_subnet_group.this.name
  vpc_security_group_ids        = [aws_security_group.database.id]
  publicly_accessible           = false
  multi_az                      = false
  storage_encrypted             = true
  kms_key_id                    = data.aws_kms_key.rds.arn
  master_user_secret_kms_key_id = data.aws_kms_key.secretsmanager.arn
  backup_retention_period       = 1
  copy_tags_to_snapshot         = true
  auto_minor_version_upgrade    = true
  deletion_protection           = false
  skip_final_snapshot           = true
  apply_immediately             = true
  tags                          = merge(var.tags, { Name = "${var.project_name}-db" })
}

