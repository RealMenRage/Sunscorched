# Cloudflare zone settings, DNS for the API, rate limits. Website (Pages) DNS is managed by Pages.

terraform {
  required_providers {
    cloudflare = { source = "cloudflare/cloudflare" }
  }
}

variable "zone_id" { type = string }
variable "api_hostname" {
  description = "e.g. api or staging-api"
  type        = string
}
variable "alb_dns_name" { type = string }

resource "cloudflare_dns_record" "api" {
  zone_id = var.zone_id
  name    = var.api_hostname
  type    = "CNAME"
  content = var.alb_dns_name
  proxied = true
  ttl     = 1
}

resource "cloudflare_zone_setting" "ssl" {
  zone_id    = var.zone_id
  setting_id = "ssl"
  value      = "strict"
}

resource "cloudflare_zone_setting" "min_tls" {
  zone_id    = var.zone_id
  setting_id = "min_tls_version"
  value      = "1.2"
}

resource "cloudflare_zone_setting" "always_https" {
  zone_id    = var.zone_id
  setting_id = "always_use_https"
  value      = "on"
}

# Authenticated Origin Pulls: Cloudflare presents a client cert; the ALB verifies it (mTLS).
resource "cloudflare_authenticated_origin_pulls_settings" "this" {
  zone_id = var.zone_id
  enabled = true
}

# Rate limits on the hottest abuse paths. Values are starting points (docs/security.md).
resource "cloudflare_ruleset" "rate_limits" {
  zone_id = var.zone_id
  name    = "sunscorch rate limits"
  kind    = "zone"
  phase   = "http_ratelimit"

  rules = [
    {
      description = "Auth endpoints"
      expression  = "(http.host eq \"${var.api_hostname}.${data.cloudflare_zone.this.name}\" and starts_with(http.request.uri.path, \"/v2/account/authenticate\"))"
      action      = "block"
      ratelimit = {
        characteristics     = ["ip.src", "cf.colo.id"]
        period              = 60
        requests_per_period = 10
        mitigation_timeout  = 600
      }
    },
    {
      description = "Gift code redemption"
      expression  = "(http.host eq \"${var.api_hostname}.${data.cloudflare_zone.this.name}\" and starts_with(http.request.uri.path, \"/svc/giftcode\"))"
      action      = "block"
      ratelimit = {
        characteristics     = ["ip.src", "cf.colo.id"]
        period              = 10
        requests_per_period = 5
        mitigation_timeout  = 600
      }
    }
  ]
}

data "cloudflare_zone" "this" {
  zone_id = var.zone_id
}
