variable "aws_region" {
  description = "AWS region of the query logs bucket."
  type        = string
  default     = "us-east-1"
}

variable "external_id" {
  description = "External ID from the Upwind console."
  type        = string
}

variable "upwind_trusted_account_id" {
  description = "Upwind AWS account from the Upwind console."
  type        = string
  default     = "340457201789"
}

variable "s3_bucket_arn" {
  description = "ARN of the bucket the Route53 Resolver query logging configurations write to."
  type        = string
}

variable "sns_topic_arn" {
  description = "ARN of an existing SNS topic in the bucket's account and region."
  type        = string
}
