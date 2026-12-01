# Subscribes the queue to a topic you already have. The module does
# not change the topic's policy or the bucket's notifications.

provider "aws" {
  region = var.aws_region
}

module "upwind_route53_resolver" {
  source = "../../modules/route53-resolver"

  external_id               = var.external_id
  upwind_trusted_account_id = var.upwind_trusted_account_id
  s3_bucket_arn             = var.s3_bucket_arn

  sns_topic_arn = var.sns_topic_arn
}
