# AWS Budgets + CloudWatch billing alarm. Applied FIRST in every account (docs/infra/topology.md).
# Billing metrics only exist in us-east-1, so this module must use a us-east-1 provider.

variable "env" { type = string }
variable "monthly_limit_usd" { type = number }
variable "alert_emails" { type = list(string) }

resource "aws_sns_topic" "billing" {
  name              = "sunscorch-${var.env}-billing-alerts"
  kms_master_key_id = "alias/aws/sns"
}

resource "aws_sns_topic_subscription" "email" {
  for_each  = toset(var.alert_emails)
  topic_arn = aws_sns_topic.billing.arn
  protocol  = "email"
  endpoint  = each.value
}

resource "aws_budgets_budget" "monthly" {
  name         = "sunscorch-${var.env}-monthly"
  budget_type  = "COST"
  limit_amount = tostring(var.monthly_limit_usd)
  limit_unit   = "USD"
  time_unit    = "MONTHLY"

  dynamic "notification" {
    for_each = [50, 80, 100]
    content {
      comparison_operator        = "GREATER_THAN"
      threshold                  = notification.value
      threshold_type             = "PERCENTAGE"
      notification_type          = "ACTUAL"
      subscriber_email_addresses = var.alert_emails
      subscriber_sns_topic_arns  = [aws_sns_topic.billing.arn]
    }
  }

  notification {
    comparison_operator        = "GREATER_THAN"
    threshold                  = 100
    threshold_type             = "PERCENTAGE"
    notification_type          = "FORECASTED"
    subscriber_email_addresses = var.alert_emails
    subscriber_sns_topic_arns  = [aws_sns_topic.billing.arn]
  }
}

# Requires "Receive Billing Alerts" enabled once in the Billing console (manual, documented in STATUS.md).
resource "aws_cloudwatch_metric_alarm" "estimated_charges" {
  alarm_name          = "sunscorch-${var.env}-estimated-charges"
  namespace           = "AWS/Billing"
  metric_name         = "EstimatedCharges"
  dimensions          = { Currency = "USD" }
  statistic           = "Maximum"
  period              = 21600
  evaluation_periods  = 1
  comparison_operator = "GreaterThanThreshold"
  threshold           = var.monthly_limit_usd
  alarm_actions       = [aws_sns_topic.billing.arn]
}

output "sns_topic_arn" { value = aws_sns_topic.billing.arn }
