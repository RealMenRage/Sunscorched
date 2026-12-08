# ElastiCache Valkey (Redis-compatible): timers, march queues, leaderboards, rate limits, claim locks, pub/sub.

variable "env" { type = string }
variable "vpc_id" { type = string }
variable "subnet_ids" { type = list(string) }
variable "allowed_sg_ids" { type = list(string) }
variable "node_type" { type = string }
variable "replicas" { type = number }

resource "aws_elasticache_subnet_group" "this" {
  name       = "sunscorch-${var.env}"
  subnet_ids = var.subnet_ids
}

resource "aws_security_group" "cache" {
  name   = "sunscorch-${var.env}-cache"
  vpc_id = var.vpc_id
  ingress {
    from_port       = 6379
    to_port         = 6379
    protocol        = "tcp"
    security_groups = var.allowed_sg_ids
  }
}

resource "random_password" "auth" {
  length  = 48
  special = false
}

resource "aws_secretsmanager_secret" "auth" {
  name = "sunscorch/${var.env}/valkey-auth"
}

resource "aws_secretsmanager_secret_version" "auth" {
  secret_id     = aws_secretsmanager_secret.auth.id
  secret_string = random_password.auth.result
}

resource "aws_elasticache_replication_group" "this" {
  replication_group_id       = "sunscorch-${var.env}"
  description                = "Sunscorch ${var.env} Valkey"
  engine                     = "valkey"
  engine_version             = "8.0"
  node_type                  = var.node_type
  num_cache_clusters         = 1 + var.replicas
  automatic_failover_enabled = var.replicas > 0
  multi_az_enabled           = var.replicas > 0
  subnet_group_name          = aws_elasticache_subnet_group.this.name
  security_group_ids         = [aws_security_group.cache.id]
  at_rest_encryption_enabled = true
  transit_encryption_enabled = true
  auth_token                 = random_password.auth.result
  snapshot_retention_limit   = var.env == "prod" ? 3 : 0
}

output "primary_endpoint" { value = aws_elasticache_replication_group.this.primary_endpoint_address }
output "auth_secret_arn" { value = aws_secretsmanager_secret.auth.arn }
