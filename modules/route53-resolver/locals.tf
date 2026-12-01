locals {
  # Set by scripts/inject-version.sh on every release.
  upwind_version = "TF-1.0.0"

  account_id = data.aws_caller_identity.current.account_id
  partition  = data.aws_partition.current.partition

  upwind_trusted_arn = "arn:${local.partition}:iam::${var.upwind_trusted_account_id}:root"

  permissions_boundary_arn = (
    var.permissions_boundary == null ? null :
    startswith(var.permissions_boundary, "arn:") ? var.permissions_boundary :
    "arn:${local.partition}:iam::${local.account_id}:policy/${var.permissions_boundary}"
  )

  default_name   = var.resource_suffix == null ? "UpwindRoute53Resolver" : "UpwindRoute53Resolver-${var.resource_suffix}"
  role_name      = coalesce(var.role_name, local.default_name)
  sns_topic_name = coalesce(var.sns_topic_name, local.default_name)
  sqs_queue_name = coalesce(var.sqs_queue_name, local.default_name)
  sqs_dlq_name   = "${local.sqs_queue_name}-dlq"
  rule_name      = coalesce(var.eventbridge_rule_name, local.default_name)

  s3_bucket_name = split(":", var.s3_bucket_arn)[5]

  # Route53 Resolver writes query logs under
  # [<prefix>/]AWSLogs/<account>/vpcdnsquerylogs/<vpc>/. The vpcdnsquerylogs
  # part keeps out the other AWS logs written under AWSLogs/, such as VPC Flow
  # Logs.
  query_logs_key_prefix   = "${var.s3_key_prefix == null ? "" : "${var.s3_key_prefix}/"}AWSLogs/"
  query_logs_key_suffix   = ".log.gz"
  query_logs_key_wildcard = "${local.query_logs_key_prefix}*/vpcdnsquerylogs/*"

  is_sns_topic_created           = var.sns_topic_arn == null
  is_eventbridge_rule_created    = var.eventbridge_create_rule && local.is_sns_topic_created
  is_bucket_notification_created = var.s3_create_bucket_notification && local.is_sns_topic_created

  sns_topic_arn = local.is_sns_topic_created ? aws_sns_topic.this[0].arn : var.sns_topic_arn

  kms_decrypt_key_arns = compact(distinct([var.s3_kms_key_arn, var.sqs_kms_key_arn]))

  tags = merge(var.tags, {
    upwind_module_version = local.upwind_version
  })
}
