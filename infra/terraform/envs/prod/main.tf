# Sunscorch prod. NOT APPLIED. Phase 2 applies this from CI after review (docs/infra/topology.md).
# Apply order: module.budgets first (targeted), confirm alarm emails, then the rest.

terraform {
  required_version = ">= 1.10"
  required_providers {
    aws        = { source = "hashicorp/aws", version = "~> 6.0" }
    cloudflare = { source = "cloudflare/cloudflare", version = "~> 5.0" }
    random     = { source = "hashicorp/random", version = "~> 3.6" }
  }
  # Filled in after bootstrap. Native S3 locking, no DynamoDB.
  # backend "s3" {
  #   bucket       = "sunscorch-tfstate-prod-<account_id>"
  #   key          = "prod/terraform.tfstate"
  #   region       = "us-east-1"
  #   encrypt      = true
  #   use_lockfile = true
  # }
}

provider "aws" {
  region = "us-east-1"
  default_tags { tags = { project = "sunscorch", env = "prod", managed_by = "terraform" } }
}

# Token comes from CLOUDFLARE_API_TOKEN in CI (scoped: Zone DNS/WAF/SSL edit on the Sunscorch zone, R2 edit).
provider "cloudflare" {}

variable "alert_emails" { type = list(string) }
variable "cloudflare_account_id" { type = string }
variable "cloudflare_zone_id" { type = string }
variable "acm_certificate_arn" { type = string }
variable "origin_mtls_trust_store_arn" { type = string }
variable "nakama_image" { type = string }
variable "frontier_image" { type = string }

module "budgets" {
  source            = "../../modules/budgets"
  env               = "prod"
  monthly_limit_usd = 500 # soft launch; $100 while only load testing (docs/BUDGET.md §7)
  alert_emails      = var.alert_emails
}

module "network" {
  source     = "../../modules/network"
  env        = "prod"
  cidr       = "10.30.0.0/16"
  azs        = ["us-east-1a", "us-east-1b"]
  enable_nat = true # TODO Phase 2: swap NAT Gateway for fck-nat on t4g.nano (docs/BUDGET.md)
}

module "ecs" {
  source                      = "../../modules/ecs_nakama"
  env                         = "prod"
  vpc_id                      = module.network.vpc_id
  public_subnet_ids           = module.network.public_subnet_ids
  private_subnet_ids          = module.network.private_subnet_ids
  acm_certificate_arn         = var.acm_certificate_arn
  origin_mtls_trust_store_arn = var.origin_mtls_trust_store_arn
  realm_cells                 = ["c01"]
  nakama_image                = var.nakama_image
  frontier_image              = var.frontier_image
  nakama_cpu                  = 2048
  nakama_memory               = 4096
  frontier_desired            = 2
  secrets = {
    DB_SECRET     = module.rds.master_secret_arn
    VALKEY_SECRET = module.cache.auth_secret_arn
  }
}

module "rds" {
  source                = "../../modules/rds"
  env                   = "prod"
  vpc_id                = module.network.vpc_id
  subnet_ids            = module.network.private_subnet_ids
  allowed_sg_ids        = [module.ecs.tasks_security_group_id]
  instance_class        = "db.t4g.medium"
  multi_az              = true
  allocated_storage_gb  = 50
  backup_retention_days = 30
  create_read_replica   = false
}

module "cache" {
  source         = "../../modules/cache"
  env            = "prod"
  vpc_id         = module.network.vpc_id
  subnet_ids     = module.network.private_subnet_ids
  allowed_sg_ids = [module.ecs.tasks_security_group_id]
  node_type      = "cache.t4g.small"
  replicas       = 1
}

module "r2" {
  source     = "../../modules/r2"
  env        = "prod"
  account_id = var.cloudflare_account_id
}

module "edge" {
  source       = "../../modules/cf_edge"
  zone_id      = var.cloudflare_zone_id
  api_hostname = "api"
  alb_dns_name = module.ecs.alb_dns_name
}
