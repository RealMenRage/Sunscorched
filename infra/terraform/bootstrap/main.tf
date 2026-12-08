# One-time bootstrap per AWS account: Terraform state bucket and the GitHub OIDC deploy role.
# Run locally once by an admin (the only local apply allowed). Everything else applies from CI.

terraform {
  required_version = ">= 1.10"
  required_providers {
    aws = { source = "hashicorp/aws", version = "~> 6.0" }
  }
}

variable "env" { type = string }
variable "region" {
  type    = string
  default = "us-east-1"
}
variable "github_repo" {
  description = "owner/repo allowed to assume the deploy role"
  type        = string
  default     = "RealMenRage/Sunscorched"
}

provider "aws" {
  region = var.region
  default_tags { tags = { project = "sunscorch", env = var.env, managed_by = "terraform" } }
}

data "aws_caller_identity" "me" {}

resource "aws_s3_bucket" "state" {
  bucket = "sunscorch-tfstate-${var.env}-${data.aws_caller_identity.me.account_id}"
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id
  versioning_configuration { status = "Enabled" }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = aws_s3_bucket.state.id
  rule {
    apply_server_side_encryption_by_default { sse_algorithm = "aws:kms" }
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket                  = aws_s3_bucket.state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_iam_openid_connect_provider" "github" {
  url            = "https://token.actions.githubusercontent.com"
  client_id_list = ["sts.amazonaws.com"]
}

data "aws_iam_policy_document" "github_assume" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]
    principals {
      type        = "Federated"
      identifiers = [aws_iam_openid_connect_provider.github.arn]
    }
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }
    # Only the GitHub Environment named after this env (which requires manual approval) may deploy.
    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["repo:${var.github_repo}:environment:${var.env}"]
    }
  }
}

resource "aws_iam_role" "deploy" {
  name               = "sunscorch-${var.env}-github-deploy"
  assume_role_policy = data.aws_iam_policy_document.github_assume.json
}

# Phase 2: replace with a least-privilege policy generated from the first successful plan
# (IAM Access Analyzer policy generation). AdministratorAccess is NOT to be attached.

output "state_bucket" { value = aws_s3_bucket.state.bucket }
output "deploy_role_arn" { value = aws_iam_role.deploy.arn }
