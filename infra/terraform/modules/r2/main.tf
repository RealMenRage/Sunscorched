# R2 bucket for OTA asset packs, served via cdn.<domain>. Zero egress fees.

terraform {
  required_providers {
    cloudflare = { source = "cloudflare/cloudflare" }
  }
}

variable "env" { type = string }
variable "account_id" { type = string }

resource "cloudflare_r2_bucket" "assets" {
  account_id = var.account_id
  name       = "sunscorch-assets-${var.env}"
  location   = "enam"
}

# Custom domain (cdn.sunscorch.com) and cache rules are attached in Phase 2 once the zone exists:
# cloudflare_r2_custom_domain + a cache ruleset in cf_edge.

output "bucket_name" { value = cloudflare_r2_bucket.assets.name }
