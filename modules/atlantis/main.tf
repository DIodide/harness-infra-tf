# Atlantis on ECS Fargate, fronted by an HTTPS ALB, with its working data on EFS.
# GitHub token + webhook secret are read from Secrets Manager at task start
# (never stored in Terraform state as plaintext).

locals {
  port = 4141

  tags = merge({
    Project   = "harness"
    Component = "atlantis"
    ManagedBy = "terraform"
  }, var.tags)

  # Server-side repo config. Pins apply requirements server-side and locks down
  # PR-driven execution: custom workflows are disabled and nothing is overridable
  # from a repo's atlantis.yaml, so a PR can't inject arbitrary `run` steps that
  # would execute (under the task role) during autoplan before approval.
  repo_config = jsonencode({
    repos = [
      {
        id                     = "/.*/"
        apply_requirements     = ["approved", "mergeable"]
        allowed_overrides      = []
        allow_custom_workflows = false
      }
    ]
  })
}

# ---------------------------------------------------------------------------
# Logs
# ---------------------------------------------------------------------------
resource "aws_cloudwatch_log_group" "this" {
  name              = "/ecs/${var.name}"
  retention_in_days = var.log_retention_days
  tags              = local.tags
}

# ---------------------------------------------------------------------------
# Security groups
# ---------------------------------------------------------------------------
resource "aws_security_group" "alb" {
  name        = "${var.name}-alb"
  description = "Atlantis ALB"
  vpc_id      = var.vpc_id
  tags        = local.tags
}

resource "aws_vpc_security_group_ingress_rule" "alb_https" {
  for_each          = toset(var.alb_ingress_cidrs)
  security_group_id = aws_security_group.alb.id
  description       = "HTTPS"
  cidr_ipv4         = each.value
  from_port         = 443
  to_port           = 443
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_ingress_rule" "alb_http" {
  for_each          = toset(var.alb_ingress_cidrs)
  security_group_id = aws_security_group.alb.id
  description       = "HTTP (redirected to HTTPS)"
  cidr_ipv4         = each.value
  from_port         = 80
  to_port           = 80
  ip_protocol       = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "alb_all" {
  security_group_id = aws_security_group.alb.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_security_group" "service" {
  name        = "${var.name}-svc"
  description = "Atlantis Fargate service"
  vpc_id      = var.vpc_id
  tags        = local.tags
}

resource "aws_vpc_security_group_ingress_rule" "svc_from_alb" {
  security_group_id            = aws_security_group.service.id
  description                  = "Atlantis port from ALB"
  referenced_security_group_id = aws_security_group.alb.id
  from_port                    = local.port
  to_port                      = local.port
  ip_protocol                  = "tcp"
}

resource "aws_vpc_security_group_egress_rule" "svc_all" {
  security_group_id = aws_security_group.service.id
  cidr_ipv4         = "0.0.0.0/0"
  ip_protocol       = "-1"
}

resource "aws_security_group" "efs" {
  name        = "${var.name}-efs"
  description = "Atlantis EFS mount targets"
  vpc_id      = var.vpc_id
  tags        = local.tags
}

resource "aws_vpc_security_group_ingress_rule" "efs_nfs" {
  security_group_id            = aws_security_group.efs.id
  description                  = "NFS from Atlantis service"
  referenced_security_group_id = aws_security_group.service.id
  from_port                    = 2049
  to_port                      = 2049
  ip_protocol                  = "tcp"
}

# ---------------------------------------------------------------------------
# EFS (persists Atlantis working data / plans across task restarts)
# ---------------------------------------------------------------------------
resource "aws_efs_file_system" "this" {
  creation_token = "${var.name}-data"
  encrypted      = true
  tags           = local.tags
}

resource "aws_efs_mount_target" "this" {
  for_each        = toset(var.service_subnet_ids)
  file_system_id  = aws_efs_file_system.this.id
  subnet_id       = each.value
  security_groups = [aws_security_group.efs.id]
}

resource "aws_efs_access_point" "this" {
  file_system_id = aws_efs_file_system.this.id
  posix_user {
    uid = 100 # atlantis user in the official image
    gid = 1000
  }
  root_directory {
    path = "/atlantis-data"
    creation_info {
      owner_uid   = 100
      owner_gid   = 1000
      permissions = "0755"
    }
  }
  tags = local.tags
}

# ---------------------------------------------------------------------------
# IAM
# ---------------------------------------------------------------------------
data "aws_iam_policy_document" "assume" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

# Execution role: pull image, write logs, read the two secrets.
resource "aws_iam_role" "execution" {
  name               = "${var.name}-exec"
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = local.tags
}

resource "aws_iam_role_policy_attachment" "execution_managed" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

data "aws_iam_policy_document" "secrets_read" {
  statement {
    actions   = ["secretsmanager:GetSecretValue"]
    resources = [var.github_token_secret_arn, var.webhook_secret_arn]
  }
}

resource "aws_iam_role_policy" "execution_secrets" {
  name   = "${var.name}-secrets"
  role   = aws_iam_role.execution.id
  policy = data.aws_iam_policy_document.secrets_read.json
}

# Task role: the identity Atlantis runs `terraform` as. Permissions come from
# var.task_role_policy_arns — scope to what the managed infra needs.
resource "aws_iam_role" "task" {
  name               = "${var.name}-task"
  assume_role_policy = data.aws_iam_policy_document.assume.json
  tags               = local.tags
}

resource "aws_iam_role_policy_attachment" "task" {
  for_each   = toset(var.task_role_policy_arns)
  role       = aws_iam_role.task.name
  policy_arn = each.value
}

# ---------------------------------------------------------------------------
# ECS task + service
# ---------------------------------------------------------------------------
resource "aws_ecs_cluster" "this" {
  name = var.name
  tags = local.tags
}

resource "aws_ecs_task_definition" "this" {
  family                   = var.name
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.cpu
  memory                   = var.memory
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn

  volume {
    name = "atlantis-data"
    efs_volume_configuration {
      file_system_id     = aws_efs_file_system.this.id
      transit_encryption = "ENABLED"
      authorization_config {
        access_point_id = aws_efs_access_point.this.id
        iam             = "DISABLED"
      }
    }
  }

  container_definitions = jsonencode([
    {
      name      = "atlantis"
      image     = var.atlantis_image
      essential = true
      command   = ["server"]
      portMappings = [
        { containerPort = local.port, protocol = "tcp" }
      ]
      mountPoints = [
        { sourceVolume = "atlantis-data", containerPath = "/home/atlantis/.atlantis" }
      ]
      environment = [
        { name = "ATLANTIS_PORT", value = tostring(local.port) },
        { name = "ATLANTIS_ATLANTIS_URL", value = var.atlantis_url },
        { name = "ATLANTIS_GH_USER", value = var.github_user },
        { name = "ATLANTIS_REPO_ALLOWLIST", value = var.repo_allowlist },
        { name = "ATLANTIS_REPO_CONFIG_JSON", value = local.repo_config },
      ]
      secrets = [
        { name = "ATLANTIS_GH_TOKEN", valueFrom = var.github_token_secret_arn },
        { name = "ATLANTIS_GH_WEBHOOK_SECRET", valueFrom = var.webhook_secret_arn },
      ]
      logConfiguration = {
        logDriver = "awslogs"
        options = {
          "awslogs-group"         = aws_cloudwatch_log_group.this.name
          "awslogs-region"        = var.region
          "awslogs-stream-prefix" = "atlantis"
        }
      }
    }
  ])

  tags = local.tags
}

resource "aws_ecs_service" "this" {
  name            = var.name
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.this.arn
  desired_count   = 1
  launch_type     = "FARGATE"

  network_configuration {
    subnets          = var.service_subnet_ids
    security_groups  = [aws_security_group.service.id]
    assign_public_ip = var.assign_public_ip
  }

  load_balancer {
    target_group_arn = aws_lb_target_group.this.arn
    container_name   = "atlantis"
    container_port   = local.port
  }

  depends_on = [aws_lb_listener.https]
  tags       = local.tags
}

# ---------------------------------------------------------------------------
# ALB
# ---------------------------------------------------------------------------
resource "aws_lb" "this" {
  name               = var.name
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb.id]
  subnets            = var.public_subnet_ids
  tags               = local.tags
}

resource "aws_lb_target_group" "this" {
  name        = var.name
  port        = local.port
  protocol    = "HTTP"
  vpc_id      = var.vpc_id
  target_type = "ip"

  health_check {
    path     = "/healthz"
    matcher  = "200"
    interval = 30
    timeout  = 5
  }

  tags = local.tags
}

resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = var.certificate_arn

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.this.arn
  }

  tags = local.tags
}

# Redirect any plain HTTP to HTTPS.
resource "aws_lb_listener" "http_redirect" {
  load_balancer_arn = aws_lb.this.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type = "redirect"
    redirect {
      port        = "443"
      protocol    = "HTTPS"
      status_code = "HTTP_301"
    }
  }

  tags = local.tags
}
