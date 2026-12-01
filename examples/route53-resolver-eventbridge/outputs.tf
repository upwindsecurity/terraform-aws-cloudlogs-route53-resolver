# The names to enter in the Upwind console when creating the integration.

output "s3_bucket_name" {
  description = "Name of the bucket that holds the query logs."
  value       = module.upwind_route53_resolver.s3_bucket_name
}

output "sns_topic_name" {
  description = "Name of the SNS topic that receives the bucket's events."
  value       = module.upwind_route53_resolver.sns_topic_name
}

output "sqs_queue_name" {
  description = "Name of the SQS queue Upwind reads."
  value       = module.upwind_route53_resolver.sqs_queue_name
}

output "iam_role_name" {
  description = "Name of the IAM role Upwind assumes."
  value       = module.upwind_route53_resolver.iam_role_name
}
