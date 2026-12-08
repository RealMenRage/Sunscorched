# PostgreSQL 16 for all persistent game data. Password is managed by RDS in Secrets Manager.

variable "env" { type = string }
variable "vpc_id" { type = string }
variable "subnet_ids" { type = list(string) }
variable "allowed_sg_ids" { type = list(string) }
variable "instance_class" { type = string }
variable "multi_az" { type = bool }
variable "allocated_storage_gb" { type = number }
variable "backup_retention_days" { type = number }
variable "create_read_replica" { type = bool }
variable "replica_instance_class" {
  type    = string
  default = "db.t4g.medium"
}

resource "aws_db_subnet_group" "this" {
  name       = "sunscorch-${var.env}"
  subnet_ids = var.subnet_ids
}

resource "aws_security_group" "db" {
  name   = "sunscorch-${var.env}-db"
  vpc_id = var.vpc_id
  ingress {
    from_port       = 5432
    to_port         = 5432
    protocol        = "tcp"
    security_groups = var.allowed_sg_ids
  }
}

resource "aws_db_parameter_group" "pg16" {
  name   = "sunscorch-${var.env}-pg16"
  family = "postgres16"
  parameter {
    name  = "rds.force_ssl"
    value = "1"
  }
  parameter {
    name  = "log_min_duration_statement"
    value = "500"
  }
}

resource "aws_db_instance" "primary" {
  identifier                          = "sunscorch-${var.env}"
  engine                              = "postgres"
  engine_version                      = "16"
  instance_class                      = var.instance_class
  allocated_storage                   = var.allocated_storage_gb
  storage_type                        = "gp3"
  storage_encrypted                   = true
  db_name                             = "sunscorch"
  username                            = "sunscorch_admin"
  manage_master_user_password         = true
  multi_az                            = var.multi_az
  db_subnet_group_name                = aws_db_subnet_group.this.name
  vpc_security_group_ids              = [aws_security_group.db.id]
  parameter_group_name                = aws_db_parameter_group.pg16.name
  backup_retention_period             = var.backup_retention_days
  deletion_protection                 = var.env == "prod"
  skip_final_snapshot                 = var.env != "prod"
  final_snapshot_identifier           = var.env == "prod" ? "sunscorch-prod-final" : null
  iam_database_authentication_enabled = true
  performance_insights_enabled        = true
  auto_minor_version_upgrade          = true
  publicly_accessible                 = false
  copy_tags_to_snapshot               = true
}

# Read replica: used by the bug-triage worker (redacted views) and analytics. Never written to.
resource "aws_db_instance" "replica" {
  count                  = var.create_read_replica ? 1 : 0
  identifier             = "sunscorch-${var.env}-replica"
  replicate_source_db    = aws_db_instance.primary.identifier
  instance_class         = var.replica_instance_class
  storage_encrypted      = true
  vpc_security_group_ids = [aws_security_group.db.id]
  parameter_group_name   = aws_db_parameter_group.pg16.name
  publicly_accessible    = false
  skip_final_snapshot    = true
}

output "endpoint" { value = aws_db_instance.primary.address }
output "master_secret_arn" { value = aws_db_instance.primary.master_user_secret[0].secret_arn }
output "replica_endpoint" { value = var.create_read_replica ? aws_db_instance.replica[0].address : null }
