# ECS Fargate cluster, ALB (Cloudflare-only ingress + mTLS), realm cells (one Nakama task each)
# and stateless frontier services. Images come from ECR, tagged by git SHA.
# Skeleton: task definitions carry the essentials; env-specific config is filled in Phase 2
# from docs/plans/backend-sharding.md.

variable "env" { type = string }
variable "vpc_id" { type = string }
variable "public_subnet_ids" { type = list(string) }
variable "private_subnet_ids" { type = list(string) }
variable "acm_certificate_arn" { type = string }
variable "origin_mtls_trust_store_arn" {
  description = "ALB trust store holding Cloudflare's Authenticated Origin Pulls CA."
  type        = string
}
variable "realm_cells" {
  description = "Realm cell ids, e.g. [\"c01\"]. Each runs exactly one Nakama task (OSS Nakama does not cluster)."
  type        = list(string)
}
variable "nakama_image" { type = string }
variable "frontier_image" { type = string }
variable "nakama_cpu" { type = number }
variable "nakama_memory" { type = number }
variable "frontier_desired" { type = number }
variable "assign_public_ip" {
  description = "Lean staging: run tasks in public subnets with a public IP (no NAT/endpoints). Inbound stays closed by the tasks security group."
  type        = bool
  default     = false
}
variable "task_subnet_ids" {
  description = "Subnets for tasks. Defaults to private_subnet_ids when empty."
  type        = list(string)
  default     = []
}
variable "secrets" {
  description = "Map of env var name => Secrets Manager ARN injected into containers."
  type        = map(string)
}

data "cloudflare_ip_ranges" "cf" {}
data "aws_region" "current" {}

resource "aws_ecs_cluster" "this" {
  name = "sunscorch-${var.env}"
  setting {
    name  = "containerInsights"
    value = "enabled"
  }
}

resource "aws_ecs_cluster_capacity_providers" "this" {
  cluster_name       = aws_ecs_cluster.this.name
  capacity_providers = ["FARGATE", "FARGATE_SPOT"]
}

resource "aws_cloudwatch_log_group" "svc" {
  for_each          = toset(concat([for c in var.realm_cells : "nakama-${c}"], ["frontier"]))
  name              = "/sunscorch/${var.env}/${each.key}"
  retention_in_days = var.env == "prod" ? 90 : 30
}

# --- ALB: only Cloudflare can reach it ---
resource "aws_security_group" "alb" {
  name   = "sunscorch-${var.env}-alb"
  vpc_id = var.vpc_id
  ingress {
    from_port        = 443
    to_port          = 443
    protocol         = "tcp"
    cidr_blocks      = data.cloudflare_ip_ranges.cf.ipv4_cidrs
    ipv6_cidr_blocks = data.cloudflare_ip_ranges.cf.ipv6_cidrs
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_security_group" "tasks" {
  name   = "sunscorch-${var.env}-tasks"
  vpc_id = var.vpc_id
  ingress {
    from_port       = 7350
    to_port         = 8080
    protocol        = "tcp"
    security_groups = [aws_security_group.alb.id]
  }
  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_lb" "this" {
  name                       = "sunscorch-${var.env}"
  load_balancer_type         = "application"
  subnets                    = var.public_subnet_ids
  security_groups            = [aws_security_group.alb.id]
  drop_invalid_header_fields = true
  idle_timeout               = 3600 # long-lived Nakama WebSockets
  enable_deletion_protection = var.env == "prod"
}

resource "aws_lb_listener" "https" {
  load_balancer_arn = aws_lb.this.arn
  port              = 443
  protocol          = "HTTPS"
  ssl_policy        = "ELBSecurityPolicy-TLS13-1-2-2021-06"
  certificate_arn   = var.acm_certificate_arn

  mutual_authentication {
    mode            = "verify"
    trust_store_arn = var.origin_mtls_trust_store_arn
  }

  default_action {
    type = "fixed-response"
    fixed_response {
      content_type = "text/plain"
      message_body = "not found"
      status_code  = "404"
    }
  }
}

# --- IAM ---
data "aws_iam_policy_document" "assume_ecs" {
  statement {
    actions = ["sts:AssumeRole"]
    principals {
      type        = "Service"
      identifiers = ["ecs-tasks.amazonaws.com"]
    }
  }
}

resource "aws_iam_role" "execution" {
  name               = "sunscorch-${var.env}-ecs-execution"
  assume_role_policy = data.aws_iam_policy_document.assume_ecs.json
}

resource "aws_iam_role_policy_attachment" "execution" {
  role       = aws_iam_role.execution.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AmazonECSTaskExecutionRolePolicy"
}

data "aws_iam_policy_document" "read_secrets" {
  statement {
    actions   = ["secretsmanager:GetSecretValue"]
    resources = values(var.secrets)
  }
}

resource "aws_iam_role_policy" "execution_secrets" {
  role   = aws_iam_role.execution.id
  policy = data.aws_iam_policy_document.read_secrets.json
}

resource "aws_iam_role" "task" {
  name               = "sunscorch-${var.env}-ecs-task"
  assume_role_policy = data.aws_iam_policy_document.assume_ecs.json
}

locals {
  task_subnets = length(var.task_subnet_ids) > 0 ? var.task_subnet_ids : var.private_subnet_ids
  secret_env   = [for k, arn in var.secrets : { name = k, valueFrom = arn }]
}

# --- Realm cells: one target group + one service with desired_count = 1 each ---
resource "aws_lb_target_group" "cell" {
  for_each    = toset(var.realm_cells)
  name        = "ss-${var.env}-${each.key}"
  port        = 7350
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = var.vpc_id
  health_check {
    path    = "/healthcheck"
    matcher = "200"
  }
}

# Client sends X-Realm-Cell (from the router RPC) so requests land on the cell that owns its State.
resource "aws_lb_listener_rule" "cell" {
  for_each     = toset(var.realm_cells)
  listener_arn = aws_lb_listener.https.arn
  priority     = 100 + index(var.realm_cells, each.key)
  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.cell[each.key].arn
  }
  condition {
    http_header {
      http_header_name = "X-Realm-Cell"
      values           = [each.key]
    }
  }
}

resource "aws_ecs_task_definition" "cell" {
  for_each                 = toset(var.realm_cells)
  family                   = "sunscorch-${var.env}-nakama-${each.key}"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = var.nakama_cpu
  memory                   = var.nakama_memory
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn
  runtime_platform {
    cpu_architecture        = "ARM64"
    operating_system_family = "LINUX"
  }
  container_definitions = jsonencode([{
    name         = "nakama"
    image        = var.nakama_image
    essential    = true
    portMappings = [{ containerPort = 7350 }]
    environment  = [{ name = "REALM_CELL_ID", value = each.key }]
    secrets      = local.secret_env
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = aws_cloudwatch_log_group.svc["nakama-${each.key}"].name
        awslogs-region        = data.aws_region.current.region
        awslogs-stream-prefix = "nakama"
      }
    }
  }])
}

resource "aws_ecs_service" "cell" {
  for_each        = toset(var.realm_cells)
  name            = "nakama-${each.key}"
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.cell[each.key].arn
  desired_count   = 1
  launch_type     = "FARGATE"
  # Single-writer cell: never run two copies at once.
  deployment_minimum_healthy_percent = 0
  deployment_maximum_percent         = 100
  network_configuration {
    subnets          = local.task_subnets
    security_groups  = [aws_security_group.tasks.id]
    assign_public_ip = var.assign_public_ip
  }
  load_balancer {
    target_group_arn = aws_lb_target_group.cell[each.key].arn
    container_name   = "nakama"
    container_port   = 7350
  }
}

# --- Frontier services (stateless, horizontally scaled) ---
resource "aws_lb_target_group" "frontier" {
  name        = "ss-${var.env}-frontier"
  port        = 8080
  protocol    = "HTTP"
  target_type = "ip"
  vpc_id      = var.vpc_id
  health_check { path = "/healthz" }
}

resource "aws_lb_listener_rule" "frontier" {
  listener_arn = aws_lb_listener.https.arn
  priority     = 10
  action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.frontier.arn
  }
  condition {
    path_pattern { values = ["/svc/*"] }
  }
}

resource "aws_ecs_task_definition" "frontier" {
  family                   = "sunscorch-${var.env}-frontier"
  requires_compatibilities = ["FARGATE"]
  network_mode             = "awsvpc"
  cpu                      = 512
  memory                   = 1024
  execution_role_arn       = aws_iam_role.execution.arn
  task_role_arn            = aws_iam_role.task.arn
  runtime_platform {
    cpu_architecture        = "ARM64"
    operating_system_family = "LINUX"
  }
  container_definitions = jsonencode([{
    name         = "frontier"
    image        = var.frontier_image
    essential    = true
    portMappings = [{ containerPort = 8080 }]
    secrets      = local.secret_env
    logConfiguration = {
      logDriver = "awslogs"
      options = {
        awslogs-group         = aws_cloudwatch_log_group.svc["frontier"].name
        awslogs-region        = data.aws_region.current.region
        awslogs-stream-prefix = "frontier"
      }
    }
  }])
}

resource "aws_ecs_service" "frontier" {
  name            = "frontier"
  cluster         = aws_ecs_cluster.this.id
  task_definition = aws_ecs_task_definition.frontier.arn
  desired_count   = var.frontier_desired
  launch_type     = "FARGATE"
  network_configuration {
    subnets          = local.task_subnets
    security_groups  = [aws_security_group.tasks.id]
    assign_public_ip = var.assign_public_ip
  }
  load_balancer {
    target_group_arn = aws_lb_target_group.frontier.arn
    container_name   = "frontier"
    container_port   = 8080
  }
}

output "alb_dns_name" { value = aws_lb.this.dns_name }
output "tasks_security_group_id" { value = aws_security_group.tasks.id }
