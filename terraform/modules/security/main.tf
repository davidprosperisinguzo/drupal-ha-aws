locals {
  security_groups = {
    alb = {
      description = "Public HTTP entry point for Drupal"
      rules = [{
        description = "HTTP from the internet"
        from_port   = 80
        to_port     = 80
        protocol    = "tcp"
        cidr_ipv4   = "0.0.0.0/0"
      }]
    }
    app = {
      description = "Drupal application hosts"
      rules = [
        {
          description  = "HTTP from the load balancer"
          from_port    = 80
          to_port      = 80
          protocol     = "tcp"
          source_group = "alb"
        },
        {
          description  = "HTTP probes from monitoring"
          from_port    = 80
          to_port      = 80
          protocol     = "tcp"
          source_group = "monitoring"
        },
        {
          description  = "Node Exporter from monitoring"
          from_port    = 9100
          to_port      = 9100
          protocol     = "tcp"
          source_group = "monitoring"
        }
      ]
    }
    efs = {
      description = "NFS access for Drupal shared uploads"
      rules = [{
        description  = "NFS from application hosts"
        from_port    = 2049
        to_port      = 2049
        protocol     = "tcp"
        source_group = "app"
      }]
    }
    monitoring = {
      description = "Monitoring host managed through Systems Manager"
      rules       = []
    }
  }
  ingress_rules = flatten([
    for group_name, group in local.security_groups : [
      for index, rule in group.rules : merge(rule, {
        key        = "${group_name}-${index}"
        group_name = group_name
      })
    ]
  ])
  runtime_parameter_arn = "arn:aws:ssm:${var.region}:${var.account_id}:parameter/${var.project_name}/runtime-config"
  image_parameter_arn   = "arn:aws:ssm:${var.region}:${var.account_id}:parameter/${var.project_name}/image"
}

resource "aws_security_group" "this" {
  for_each    = local.security_groups
  name        = "${var.project_name}-${each.key}"
  description = each.value.description
  vpc_id      = var.vpc_id
  tags        = merge(var.tags, { Name = "${var.project_name}-${each.key}" })
}

resource "aws_vpc_security_group_ingress_rule" "this" {
  for_each = { for rule in local.ingress_rules : rule.key => rule }

  security_group_id            = aws_security_group.this[each.value.group_name].id
  description                  = each.value.description
  from_port                    = each.value.from_port
  to_port                      = each.value.to_port
  ip_protocol                  = each.value.protocol
  cidr_ipv4                    = try(each.value.cidr_ipv4, null)
  referenced_security_group_id = try(aws_security_group.this[each.value.source_group].id, null)
}

resource "aws_vpc_security_group_egress_rule" "all" {
  for_each          = aws_security_group.this
  security_group_id = each.value.id
  description       = "Outbound traffic"
  ip_protocol       = "-1"
  cidr_ipv4         = "0.0.0.0/0"
}

resource "aws_iam_role" "app" {
  name = "${var.project_name}-app"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "app_ssm" {
  role       = aws_iam_role.app.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "app" {
  name = "${var.project_name}-app-runtime"
  role = aws_iam_role.app.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect   = "Allow"
        Action   = ["ecr:GetAuthorizationToken"]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ecr:BatchCheckLayerAvailability",
          "ecr:BatchGetImage",
          "ecr:GetDownloadUrlForLayer"
        ]
        Resource = var.ecr_repository_arn
      },
      {
        Effect   = "Allow"
        Action   = ["ssm:GetParameter"]
        Resource = [local.runtime_parameter_arn, local.image_parameter_arn]
      },
      {
        Effect   = "Allow"
        Action   = ["kms:Decrypt"]
        Resource = "*"
        Condition = {
          StringEquals = {
            "kms:ResourceAliases" = "alias/aws/ssm"
          }
        }
      },
      {
        Effect = "Allow"
        Action = [
          "logs:CreateLogStream",
          "logs:PutLogEvents",
          "logs:DescribeLogStreams"
        ]
        Resource = "${var.application_log_group_arn}:*"
      },
      {
        Effect   = "Allow"
        Action   = ["cloudwatch:PutMetricData"]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "${aws_s3_bucket.ansible_transfer.arn}/*"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket", "s3:GetBucketLocation"]
        Resource = aws_s3_bucket.ansible_transfer.arn
      }
    ]
  })
}

resource "aws_iam_instance_profile" "app" {
  name = "${var.project_name}-app"
  role = aws_iam_role.app.name
}

resource "aws_iam_role" "monitoring" {
  name = "${var.project_name}-monitoring"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect    = "Allow"
      Principal = { Service = "ec2.amazonaws.com" }
      Action    = "sts:AssumeRole"
    }]
  })
  tags = var.tags
}

resource "aws_iam_role_policy_attachment" "monitoring_ssm" {
  role       = aws_iam_role.monitoring.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}

resource "aws_iam_role_policy" "monitoring" {
  name = "${var.project_name}-monitoring-discovery"
  role = aws_iam_role.monitoring.id
  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Action = [
        "ec2:DescribeInstances",
        "cloudwatch:GetMetricData",
        "cloudwatch:GetMetricStatistics",
        "cloudwatch:PutMetricData",
        "cloudwatch:ListMetrics"
      ]
      Resource = "*"
      }, {
      Effect = "Allow"
      Action = [
        "logs:CreateLogStream",
        "logs:PutLogEvents",
        "logs:DescribeLogStreams"
      ]
      Resource = "arn:aws:logs:${var.region}:${var.account_id}:log-group:/${var.project_name}/monitoring:*"
      }, {
      Effect = "Allow"
      Action = [
        "s3:GetObject",
        "s3:PutObject",
        "s3:DeleteObject"
      ]
      Resource = "${aws_s3_bucket.ansible_transfer.arn}/*"
      }, {
      Effect   = "Allow"
      Action   = ["s3:ListBucket", "s3:GetBucketLocation"]
      Resource = aws_s3_bucket.ansible_transfer.arn
    }]
  })
}

resource "aws_iam_instance_profile" "monitoring" {
  name = "${var.project_name}-monitoring"
  role = aws_iam_role.monitoring.name
}

resource "aws_s3_bucket" "ansible_transfer" {
  bucket        = var.transfer_bucket_name
  force_destroy = true
  tags          = var.tags
}

resource "aws_s3_bucket_public_access_block" "ansible_transfer" {
  bucket                  = aws_s3_bucket.ansible_transfer.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "ansible_transfer" {
  bucket = aws_s3_bucket.ansible_transfer.id
  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "ansible_transfer" {
  bucket = aws_s3_bucket.ansible_transfer.id
  rule {
    id     = "expire-ansible-transfer-files"
    status = "Enabled"
    filter {}
    expiration {
      days = 1
    }
  }
}

resource "aws_ssm_parameter" "image" {
  name        = "/${var.project_name}/image"
  description = "Desired Drupal image URI"
  type        = "String"
  value       = var.initial_image_uri
  lifecycle {
    ignore_changes = [value]
  }
  tags = var.tags
}

