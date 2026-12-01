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

variable "kms_key_arn" {
  description = "ARN of the customer-managed KMS key that encrypts the bucket, and that encrypts the created topic and queues."
  type        = string
}
