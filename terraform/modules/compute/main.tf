locals {
  ecr_repository_name     = "${var.project_name}/drupal"
  application_log_name    = "/${var.project_name}/application"
  monitoring_log_name     = "/${var.project_name}/monitoring"
  runtime_parameter_arn   = "arn:aws:ssm:${var.region}:${var.account_id}:parameter/${var.project_name}/runtime-config"
  image_parameter_arn     = "arn:aws:ssm:${var.region}:${var.account_id}:parameter/${var.project_name}/image"
  github_repository_name  = split("/", var.github_repository)[1]
  github_repository_owner = split("/", var.github_repository)[0]
  github_oidc_subject     = "repo:${local.github_repository_owner}@${var.github_owner_id}/${local.github_repository_name}@${var.github_repository_id}:environment:production"
}

resource "aws_lb" "this" {
  name                       = "${var.project_name}-alb"
  internal                   = false
  load_balancer_type         = "application"
  security_groups            = [var.alb_security_group_id]
  subnets                    = var.public_subnet_ids
  enable_deletion_protection = false
  tags                       = merge(var.tags, { Name = "${var.project_name}-alb" })
}

resource "aws_lb_target_group" "app" {
  name        = "${var.project_name}-app"
  port        = 80
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "instance"

  health_check {
    enabled             = true
    path                = "/healthz.html"
    matcher             = "200"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }
  tags = var.tags
}

resource "aws_lb_listener" "http" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"
  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app.arn
  }
}

resource "aws_ecr_repository" "drupal" {
  name                 = local.ecr_repository_name
  image_tag_mutability = "IMMUTABLE"
  force_delete         = true
  image_scanning_configuration {
    scan_on_push = true
  }
  encryption_configuration {
    encryption_type = "AES256"
  }
  tags = merge(var.tags, { Name = local.ecr_repository_name })
}

resource "aws_efs_file_system" "uploads" {
  creation_token  = "${var.project_name}-uploads"
  encrypted       = true
  throughput_mode = "bursting"
  lifecycle_policy {
    transition_to_ia = "AFTER_30_DAYS"
  }
  tags = merge(var.tags, { Name = "${var.project_name}-uploads" })
}

resource "aws_efs_mount_target" "uploads" {
  count           = length(var.app_subnet_ids)
  file_system_id  = aws_efs_file_system.uploads.id
  subnet_id       = var.app_subnet_ids[count.index]
  security_groups = [var.efs_security_group_id]
}

resource "aws_cloudwatch_log_group" "application" {
  name              = local.application_log_name
  retention_in_days = var.log_retention_days
  tags              = var.tags
}

resource "aws_cloudwatch_log_group" "monitoring" {
  name              = local.monitoring_log_name
  retention_in_days = var.log_retention_days
  tags              = var.tags
}

resource "aws_launch_template" "app" {
  name_prefix            = "${var.project_name}-app-"
  image_id               = var.ami_id
  instance_type          = var.instance_type
  vpc_security_group_ids = [var.app_security_group_id]
  iam_instance_profile {
    name = var.app_instance_profile_name
  }
  metadata_options {
    http_endpoint               = "enabled"
    http_tokens                 = "required"
    http_put_response_hop_limit = 1
  }
  user_data = base64encode(templatefile("${path.module}/../../user_data.sh.tftpl", {
    aws_region               = var.region
    project_name             = var.project_name
    runtime_config_parameter = var.runtime_config_parameter_name
    image_parameter          = var.image_parameter_name
    efs_id                   = aws_efs_file_system.uploads.id
    compose_yaml_b64         = base64encode(file("${path.module}/../../../app/compose.yaml"))
    log_group                = aws_cloudwatch_log_group.application.name
  }))

  tag_specifications {
    resource_type = "instance"
    tags          = merge(var.tags, { Name = "${var.project_name}-app-instance", Role = "app" })
  }
  lifecycle {
    create_before_destroy = true
  }
}

resource "aws_autoscaling_group" "app" {
  name                      = "${var.project_name}-app"
  min_size                  = 0
  max_size                  = var.app_max_size
  desired_capacity          = 0
  vpc_zone_identifier       = var.app_subnet_ids
  target_group_arns         = [aws_lb_target_group.app.arn]
  health_check_type         = "ELB"
  health_check_grace_period = 600

  launch_template {
    id      = aws_launch_template.app.id
    version = "$Latest"
  }

  dynamic "tag" {
    for_each = merge(var.tags, { Name = "${var.project_name}-app", Role = "app" })
    content {
      key                 = tag.key
      value               = tag.value
      propagate_at_launch = true
    }
  }

  lifecycle {
    ignore_changes = [desired_capacity, min_size]
  }
}

resource "aws_autoscaling_policy" "app_cpu" {
  name                   = "${var.project_name}-cpu-target"
  autoscaling_group_name = aws_autoscaling_group.app.name
  policy_type            = "TargetTrackingScaling"

  target_tracking_configuration {
    predefined_metric_specification {
      predefined_metric_type = "ASGAverageCPUUtilization"
    }
    target_value     = 60
    disable_scale_in = false
  }
}

resource "aws_instance" "monitoring" {
  ami                         = var.ami_id
  instance_type               = var.instance_type
  subnet_id                   = var.app_subnet_ids[0]
  vpc_security_group_ids      = [var.monitoring_security_group_id]
  iam_instance_profile        = var.monitoring_instance_profile_name
  associate_public_ip_address = false
  metadata_options {
    http_tokens = "required"
  }
  tags = merge(var.tags, { Name = "${var.project_name}-monitoring", Role = "monitoring" })
}

resource "aws_sns_topic" "alerts" {
  name = "${var.project_name}-alerts"
  tags = var.tags
}

resource "aws_sns_topic_subscription" "email" {
  count     = var.alarm_email == "" ? 0 : 1
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = var.alarm_email
}

resource "aws_cloudwatch_metric_alarm" "app_cpu" {
  alarm_name          = "${var.project_name}-asg-high-cpu"
  alarm_description   = "Average CPU across the Drupal Auto Scaling Group is high."
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "CPUUtilization"
  namespace           = "AWS/EC2"
  period              = 300
  statistic           = "Average"
  threshold           = 80
  dimensions          = { AutoScalingGroupName = aws_autoscaling_group.app.name }
  treat_missing_data  = "notBreaching"
  alarm_actions       = var.alarm_email == "" ? [] : [aws_sns_topic.alerts.arn]
  tags                = var.tags
}

resource "aws_cloudwatch_metric_alarm" "db_connections" {
  alarm_name          = "${var.project_name}-rds-connections"
  alarm_description   = "RDS connections exceed the demo threshold."
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "DatabaseConnections"
  namespace           = "AWS/RDS"
  period              = 300
  statistic           = "Average"
  threshold           = 30
  dimensions          = { DBInstanceIdentifier = var.db_identifier }
  treat_missing_data  = "notBreaching"
  alarm_actions       = var.alarm_email == "" ? [] : [aws_sns_topic.alerts.arn]
  tags                = var.tags
}

resource "aws_cloudwatch_metric_alarm" "unhealthy_targets" {
  alarm_name          = "${var.project_name}-unhealthy-targets"
  alarm_description   = "The Drupal load balancer has one or more unhealthy targets."
  comparison_operator = "GreaterThanThreshold"
  evaluation_periods  = 2
  metric_name         = "UnHealthyHostCount"
  namespace           = "AWS/ApplicationELB"
  period              = 300
  statistic           = "Average"
  threshold           = 0
  dimensions = {
    LoadBalancer = aws_lb.this.arn_suffix
    TargetGroup  = aws_lb_target_group.app.arn_suffix
  }
  treat_missing_data = "notBreaching"
  alarm_actions      = var.alarm_email == "" ? [] : [aws_sns_topic.alerts.arn]
  tags               = var.tags
}

data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}

resource "aws_iam_role" "github_actions" {
  name = "${var.project_name}-github-actions"
  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Federated = data.aws_iam_openid_connect_provider.github.arn
      }
      Action = "sts:AssumeRoleWithWebIdentity"
      Condition = {
        StringEquals = {
          "token.actions.githubusercontent.com:aud" = "sts.amazonaws.com"
          "token.actions.githubusercontent.com:sub" = local.github_oidc_subject
        }
      }
    }]
  })
  tags = var.tags
}

resource "aws_iam_role_policy" "github_actions" {
  name = "${var.project_name}-github-deploy"
  role = aws_iam_role.github_actions.id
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
          "ecr:BatchGetImage",
          "ecr:BatchCheckLayerAvailability",
          "ecr:CompleteLayerUpload",
          "ecr:DescribeImages",
          "ecr:InitiateLayerUpload",
          "ecr:PutImage",
          "ecr:UploadLayerPart"
        ]
        Resource = aws_ecr_repository.drupal.arn
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObject",
          "s3:PutObject",
          "s3:DeleteObject"
        ]
        Resource = "${var.transfer_bucket_arn}/*"
      },
      {
        Effect   = "Allow"
        Action   = ["s3:ListBucket", "s3:GetBucketLocation"]
        Resource = var.transfer_bucket_arn
      },
      {
        Effect   = "Allow"
        Action   = ["secretsmanager:GetSecretValue"]
        Resource = var.db_secret_arn
      },
      {
        Effect   = "Allow"
        Action   = ["ssm:PutParameter"]
        Resource = [local.runtime_parameter_arn, local.image_parameter_arn]
      },
      {
        Effect   = "Allow"
        Action   = ["kms:Encrypt"]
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
          "ssm:DescribeInstanceInformation",
          "ssm:DescribeSessions",
          "ssm:StartSession",
          "ssm:TerminateSession"
        ]
        Resource = "*"
      },
      {
        Effect = "Allow"
        Action = [
          "ec2:DescribeInstances",
          "ec2:DescribeAvailabilityZones",
          "autoscaling:DescribeAutoScalingGroups",
          "autoscaling:CancelInstanceRefresh",
          "autoscaling:DescribeInstanceRefreshes",
          "autoscaling:DescribeScalingActivities",
          "autoscaling:StartInstanceRefresh",
          "autoscaling:UpdateAutoScalingGroup",
          "elasticloadbalancing:DescribeTargetHealth"
        ]
        Resource = "*"
      }
    ]
  })
}

