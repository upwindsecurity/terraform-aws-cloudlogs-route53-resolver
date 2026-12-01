output "s3_bucket_arn" {
  description = "ARN of the bucket that holds the query logs."
  value       = var.s3_bucket_arn
}

output "s3_bucket_name" {
  description = "Name of the bucket that holds the query logs."
  value       = local.s3_bucket_name
}

output "sns_topic_arn" {
  description = "ARN of the SNS topic that receives the bucket's events (given or created)."
  value       = local.sns_topic_arn
}

output "sns_topic_name" {
  description = "Name of the SNS topic that receives the bucket's events."
  value       = split(":", local.sns_topic_arn)[5]
}

output "sqs_queue_arn" {
  description = "ARN of the SQS queue Upwind reads."
  value       = aws_sqs_queue.this.arn
}

output "sqs_queue_url" {
  description = "URL of the SQS queue Upwind reads."
  value       = aws_sqs_queue.this.url
}

output "sqs_queue_name" {
  description = "Name of the SQS queue Upwind reads."
  value       = aws_sqs_queue.this.name
}

output "sqs_dlq_arn" {
  description = "ARN of the dead-letter queue."
  value       = aws_sqs_queue.dlq.arn
}

output "iam_role_arn" {
  description = "ARN of the IAM role Upwind assumes."
  value       = aws_iam_role.upwind.arn
}

output "iam_role_name" {
  description = "Name of the IAM role Upwind assumes, after its path without the leading slash when role_path is set. Give it to Upwind as the role name."
  value       = "${trimprefix(var.role_path, "/")}${aws_iam_role.upwind.name}"
}

output "eventbridge_rule_arn" {
  description = "ARN of the EventBridge rule, or null when none is created."
  value       = one(aws_cloudwatch_event_rule.this[*].arn)
}

output "eventbridge_rule_name" {
  description = "Name of the EventBridge rule, or null when none is created."
  value       = one(aws_cloudwatch_event_rule.this[*].name)
}
