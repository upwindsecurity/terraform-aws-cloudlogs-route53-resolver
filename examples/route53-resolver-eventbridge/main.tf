# Forwards the bucket's new query log files through an EventBridge rule. The
# bucket's existing notifications are left as they are.

provider "aws" {
  region = var.aws_region
}

module "upwind_route53_resolver" {
  source = "../../modules/route53-resolver"

  external_id               = var.external_id
  upwind_trusted_account_id = var.upwind_trusted_account_id
  s3_bucket_arn             = var.s3_bucket_arn
  s3_key_prefix             = var.s3_key_prefix

  eventbridge_create_rule = true
}
