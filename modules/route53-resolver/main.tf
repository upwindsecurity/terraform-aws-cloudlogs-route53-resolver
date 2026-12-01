data "aws_caller_identity" "current" {}
data "aws_partition" "current" {}

resource "aws_sns_topic" "this" {
  count             = local.is_sns_topic_created ? 1 : 0
  name              = local.sns_topic_name
  kms_master_key_id = var.sns_kms_key_arn
  tags              = local.tags
}

resource "aws_sns_topic_policy" "this" {
  count = local.is_sns_topic_created ? 1 : 0
  arn   = aws_sns_topic.this[0].arn

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      local.is_eventbridge_rule_created ? {
        Sid       = "AllowEventBridgeToPublish"
        Effect    = "Allow"
        Principal = { Service = "events.amazonaws.com" }
        Action    = "sns:Publish"
        Resource  = aws_sns_topic.this[0].arn
        Condition = {
          ArnEquals = { "aws:SourceArn" = aws_cloudwatch_event_rule.this[0].arn }
        }
        } : {
        Sid       = "AllowS3BucketToPublish"
        Effect    = "Allow"
        Principal = { Service = "s3.amazonaws.com" }
        Action    = "sns:Publish"
        Resource  = aws_sns_topic.this[0].arn
        Condition = {
          ArnLike      = { "aws:SourceArn" = var.s3_bucket_arn }
          StringEquals = { "aws:SourceAccount" = local.account_id }
        }
      }
    ]
  })
}

# Replaces any notification configuration the bucket already has.
resource "aws_s3_bucket_notification" "this" {
  count  = local.is_bucket_notification_created ? 1 : 0
  bucket = local.s3_bucket_name

  topic {
    topic_arn     = local.sns_topic_arn
    events        = ["s3:ObjectCreated:*"]
    filter_prefix = local.query_logs_key_prefix
    filter_suffix = local.query_logs_key_suffix
  }

  depends_on = [aws_sns_topic_policy.this]
}

resource "aws_cloudwatch_event_rule" "this" {
  count       = local.is_eventbridge_rule_created ? 1 : 0
  name        = local.rule_name
  description = var.eventbridge_rule_description
  tags        = local.tags

  # One wildcard, because separate prefix and suffix filters in a list match
  # either one.
  event_pattern = jsonencode({
    source        = ["aws.s3"]
    "detail-type" = ["Object Created"]
    detail = {
      bucket = { name = [local.s3_bucket_name] }
      object = { key = [{ wildcard = "${local.query_logs_key_wildcard}${local.query_logs_key_suffix}" }] }
    }
  })
}

resource "aws_cloudwatch_event_target" "this" {
  count     = local.is_eventbridge_rule_created ? 1 : 0
  rule      = aws_cloudwatch_event_rule.this[0].name
  target_id = "SendToSNS"
  arn       = local.sns_topic_arn

  depends_on = [aws_sns_topic_policy.this]
}

# A message keeps its original enqueue time when it moves to the dead-letter
# queue, so this queue retains messages 4 days longer than the main queue
# (AWS default, 4 days); otherwise they could expire on arrival.
resource "aws_sqs_queue" "dlq" {
  name                      = local.sqs_dlq_name
  message_retention_seconds = 691200
  kms_master_key_id         = var.sqs_kms_key_arn
  sqs_managed_sse_enabled   = var.sqs_kms_key_arn == null ? true : null
  tags                      = local.tags
}

resource "aws_sqs_queue" "this" {
  name                       = local.sqs_queue_name
  visibility_timeout_seconds = var.sqs_visibility_timeout_seconds
  kms_master_key_id          = var.sqs_kms_key_arn
  sqs_managed_sse_enabled    = var.sqs_kms_key_arn == null ? true : null
  tags                       = local.tags

  redrive_policy = jsonencode({
    deadLetterTargetArn = aws_sqs_queue.dlq.arn
    maxReceiveCount     = var.sqs_dlq_max_receive_count
  })
}

resource "aws_sqs_queue_policy" "this" {
  queue_url = aws_sqs_queue.this.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Sid       = "AllowSNSToSendMessage"
        Effect    = "Allow"
        Principal = { Service = "sns.amazonaws.com" }
        Action    = "sqs:SendMessage"
        Resource  = aws_sqs_queue.this.arn
        Condition = {
          ArnEquals = { "aws:SourceArn" = local.sns_topic_arn }
        }
      }
    ]
  })
}

resource "aws_sns_topic_subscription" "this" {
  topic_arn = local.sns_topic_arn
  protocol  = "sqs"
  endpoint  = aws_sqs_queue.this.arn

  depends_on = [aws_sqs_queue_policy.this]

  # Checked here because the subscription is always created, unlike the topic.
  lifecycle {
    precondition {
      condition     = !(var.sns_topic_arn != null && var.sns_topic_name != null)
      error_message = "Set sns_topic_arn to use an existing topic or sns_topic_name to name a new one, not both."
    }
    precondition {
      condition     = !(var.sns_topic_arn != null && var.eventbridge_create_rule)
      error_message = "eventbridge_create_rule needs a topic created by the module; an existing sns_topic_arn must already receive the bucket's events."
    }
    precondition {
      condition     = !(var.sns_topic_arn != null && var.s3_create_bucket_notification)
      error_message = "s3_create_bucket_notification needs a topic created by the module; an existing sns_topic_arn must already receive the bucket's events."
    }
    precondition {
      condition     = !(var.s3_create_bucket_notification && var.eventbridge_create_rule)
      error_message = "Set s3_create_bucket_notification or eventbridge_create_rule, not both."
    }
  }
}

resource "aws_iam_role" "upwind" {
  name                 = local.role_name
  path                 = var.role_path
  permissions_boundary = local.permissions_boundary_arn
  tags                 = local.tags

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Principal = { AWS = local.upwind_trusted_arn }
        Action    = "sts:AssumeRole"
        Condition = {
          StringEquals = { "sts:ExternalId" = var.external_id }
        }
      }
    ]
  })
}

resource "aws_iam_role_policy" "upwind" {
  name = var.role_inline_policy_name
  role = aws_iam_role.upwind.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = concat(
      [
        {
          Sid      = "ListBucket"
          Effect   = "Allow"
          Action   = ["s3:ListBucket"]
          Resource = var.s3_bucket_arn
        },
        {
          Sid      = "ReadQueryLogs"
          Effect   = "Allow"
          Action   = ["s3:GetObject"]
          Resource = "${var.s3_bucket_arn}/${local.query_logs_key_wildcard}"
        },
        {
          Sid    = "ConsumeQueue"
          Effect = "Allow"
          Action = [
            "sqs:ReceiveMessage",
            "sqs:DeleteMessage",
            "sqs:ChangeMessageVisibility",
            "sqs:GetQueueUrl",
            "sqs:GetQueueAttributes"
          ]
          Resource = aws_sqs_queue.this.arn
        }
      ],
      length(local.kms_decrypt_key_arns) > 0 ? [
        {
          Sid      = "DecryptBucketAndQueue"
          Effect   = "Allow"
          Action   = ["kms:Decrypt"]
          Resource = local.kms_decrypt_key_arns
        }
      ] : []
    )
  })
}
