# A bucket encrypted with a customer-managed KMS key, connected with an S3
# bucket notification. The same key encrypts the created topic and queues.

provider "aws" {
  region = var.aws_region
}

module "upwind_route53_resolver" {
  source = "../../modules/route53-resolver"

  external_id               = var.external_id
  upwind_trusted_account_id = var.upwind_trusted_account_id
  s3_bucket_arn             = var.s3_bucket_arn

  # Replaces the bucket's existing notification configuration.
  s3_create_bucket_notification = true

  s3_kms_key_arn  = var.kms_key_arn
  sns_kms_key_arn = var.kms_key_arn
  sqs_kms_key_arn = var.kms_key_arn
}
