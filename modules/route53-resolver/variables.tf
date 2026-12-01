variable "external_id" {
  description = "External ID that Upwind must pass to assume the IAM role. Use the one the Upwind console shows."
  type        = string

  validation {
    # RE2 caps a repeat count at 1000, so the length is checked apart.
    condition     = length(var.external_id) >= 2 && length(var.external_id) <= 1224 && can(regex("^[\\w+=,.@:/-]+$", var.external_id))
    error_message = "external_id must be 2 to 1224 letters, digits or the characters _+=,.@:/-."
  }
}

variable "upwind_trusted_account_id" {
  description = "Upwind AWS account allowed to assume the IAM role. The Upwind console shows the one for your Upwind region."
  type        = string
  default     = "340457201789"

  validation {
    condition     = can(regex("^[0-9]{12}$", var.upwind_trusted_account_id))
    error_message = "upwind_trusted_account_id must be a 12-digit AWS account ID."
  }
}

variable "s3_bucket_arn" {
  description = "ARN of the existing S3 bucket that the Route53 Resolver query logging configurations write to. It must be in the provider's account and region."
  type        = string

  validation {
    condition     = can(regex("^arn:aws[a-z-]*:s3:::[a-z0-9][a-z0-9.-]{1,61}[a-z0-9]$", var.s3_bucket_arn))
    error_message = "s3_bucket_arn must be an S3 bucket ARN (arn:aws:s3:::<bucket-name>)."
  }
}

variable "s3_key_prefix" {
  description = "Prefix (folder) the query logging configurations write under in the bucket, without leading or trailing slash. Leave null when they write to the bucket root, under AWSLogs/."
  type        = string
  default     = null

  validation {
    condition     = var.s3_key_prefix == null || can(regex("^[a-zA-Z0-9._-]+(/[a-zA-Z0-9._-]+)*$", var.s3_key_prefix))
    error_message = "s3_key_prefix must only contain letters, digits, hyphens, underscores, periods and slashes, and must not start or end with a slash."
  }
}

variable "s3_kms_key_arn" {
  description = "ARN of the customer-managed KMS key that encrypts the bucket. The IAM role gets kms:Decrypt on it; the key policy must allow the role, or delegate to IAM. Not needed for the AWS-managed aws/s3 key."
  type        = string
  default     = null

  validation {
    condition     = var.s3_kms_key_arn == null || can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]+:[0-9]{12}:key/[a-zA-Z0-9-]+$", var.s3_kms_key_arn))
    error_message = "s3_kms_key_arn must be a KMS key ARN (arn:aws:kms:<region>:<account>:key/<key-id>), not an alias."
  }
}

variable "s3_create_bucket_notification" {
  description = "Send the bucket's new query log files to the created SNS topic with an S3 bucket notification. This replaces the bucket's existing notification configuration; use eventbridge_create_rule if it is in use. Needs a created topic, and cannot be set with eventbridge_create_rule."
  type        = bool
  default     = false
}

variable "eventbridge_create_rule" {
  description = "Send the bucket's new query log files to the created SNS topic through an EventBridge rule. The bucket must have EventBridge notifications turned on. Needs a created topic, and cannot be set with s3_create_bucket_notification."
  type        = bool
  default     = false
}

variable "eventbridge_rule_name" {
  description = "Name of the EventBridge rule. Defaults to UpwindRoute53Resolver, or UpwindRoute53Resolver-<resource_suffix>."
  type        = string
  default     = null

  validation {
    condition     = var.eventbridge_rule_name == null || can(regex("^[a-zA-Z0-9-_]+$", var.eventbridge_rule_name))
    error_message = "eventbridge_rule_name must only contain letters, digits, hyphens and underscores."
  }
}

variable "eventbridge_rule_description" {
  description = "Description of the EventBridge rule."
  type        = string
  default     = "EventBridge rule for Route53 query log files created in S3"
}

variable "sns_topic_arn" {
  description = "ARN of an existing SNS topic to subscribe the queue to, in the bucket's account and region. The module does not change its policy or the bucket's notifications. Leave null to create a topic."
  type        = string
  default     = null

  validation {
    condition     = var.sns_topic_arn == null || can(regex("^arn:aws[a-z-]*:sns:[a-z0-9-]+:[0-9]{12}:[a-zA-Z0-9-_]+$", var.sns_topic_arn))
    error_message = "sns_topic_arn must be an SNS topic ARN."
  }
}

variable "sns_topic_name" {
  description = "Name of the created SNS topic. Cannot be set with sns_topic_arn. Defaults to UpwindRoute53Resolver, or UpwindRoute53Resolver-<resource_suffix>."
  type        = string
  default     = null

  validation {
    condition     = var.sns_topic_name == null || can(regex("^[a-zA-Z0-9-_]{1,256}$", var.sns_topic_name))
    error_message = "sns_topic_name must be at most 256 letters, digits, hyphens and underscores."
  }
}

variable "sns_kms_key_arn" {
  description = "ARN of the customer-managed KMS key that encrypts the created SNS topic. The key policy must allow s3.amazonaws.com (or events.amazonaws.com with eventbridge_create_rule) kms:GenerateDataKey* and kms:Decrypt. The AWS-managed aws/sns key does not work."
  type        = string
  default     = null

  validation {
    condition     = var.sns_kms_key_arn == null || can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]+:[0-9]{12}:key/[a-zA-Z0-9-]+$", var.sns_kms_key_arn))
    error_message = "sns_kms_key_arn must be a KMS key ARN (arn:aws:kms:<region>:<account>:key/<key-id>), not an alias."
  }
}

variable "sqs_queue_name" {
  description = "Name of the SQS queue; the dead-letter queue is <name>-dlq. Defaults to UpwindRoute53Resolver, or UpwindRoute53Resolver-<resource_suffix>."
  type        = string
  default     = null

  validation {
    condition     = var.sqs_queue_name == null || can(regex("^[a-zA-Z0-9-_]{1,76}$", var.sqs_queue_name))
    error_message = "sqs_queue_name must be at most 76 letters, digits, hyphens and underscores."
  }
}

variable "sqs_kms_key_arn" {
  description = "ARN of the customer-managed KMS key that encrypts the queue and its dead-letter queue. Leave null for SQS-managed encryption. The IAM role gets kms:Decrypt on it; the key policy must allow sns.amazonaws.com kms:GenerateDataKey* and kms:Decrypt, and allow the role or delegate to IAM."
  type        = string
  default     = null

  validation {
    condition     = var.sqs_kms_key_arn == null || can(regex("^arn:aws[a-z-]*:kms:[a-z0-9-]+:[0-9]{12}:key/[a-zA-Z0-9-]+$", var.sqs_kms_key_arn))
    error_message = "sqs_kms_key_arn must be a KMS key ARN (arn:aws:kms:<region>:<account>:key/<key-id>), not an alias."
  }
}

variable "sqs_visibility_timeout_seconds" {
  description = "How long a received message stays hidden from other consumers, in seconds."
  type        = number
  default     = 300

  validation {
    condition     = var.sqs_visibility_timeout_seconds >= 0 && var.sqs_visibility_timeout_seconds <= 43200
    error_message = "sqs_visibility_timeout_seconds must be between 0 and 43200."
  }
}

variable "sqs_dlq_max_receive_count" {
  description = "How many times a message is received before it moves to the dead-letter queue."
  type        = number
  default     = 5

  validation {
    condition     = var.sqs_dlq_max_receive_count >= 1 && var.sqs_dlq_max_receive_count <= 1000
    error_message = "sqs_dlq_max_receive_count must be between 1 and 1000."
  }
}

variable "role_name" {
  description = "Name of the IAM role Upwind assumes. Defaults to UpwindRoute53Resolver, or UpwindRoute53Resolver-<resource_suffix>."
  type        = string
  default     = null

  validation {
    condition     = var.role_name == null || can(regex("^[a-zA-Z0-9+=,.@_-]{1,64}$", var.role_name))
    error_message = "role_name must be at most 64 letters, digits or the characters +=,.@_-."
  }
}

variable "role_inline_policy_name" {
  description = "Name of the IAM role's inline policy."
  type        = string
  default     = "Route53ResolverQueryLogsAccessPolicy"
}

variable "role_path" {
  description = "IAM path of the role, starting and ending with a slash (e.g. /security/). With a path, give Upwind the iam_role_name output, which includes it."
  type        = string
  default     = "/"

  validation {
    condition     = length(var.role_path) <= 512 && can(regex("^/([a-zA-Z0-9_+=,.@-]+/)*$", var.role_path))
    error_message = "role_path must start and end with a slash, with letters, digits and the characters _+=,.@- between them."
  }
}

variable "permissions_boundary" {
  description = "Existing IAM permissions boundary policy to attach to the IAM role: its ARN, or its name (with any path, no leading slash) in the provider's account. Leave null for no boundary."
  type        = string
  default     = null

  validation {
    condition     = var.permissions_boundary == null || can(regex("^arn:aws[a-z-]*:iam::[0-9]{12}:policy/.+$", var.permissions_boundary)) || can(regex("^[a-zA-Z0-9+=,.@_-][a-zA-Z0-9+=,.@_/-]*$", var.permissions_boundary))
    error_message = "permissions_boundary must be an IAM policy ARN, or a policy name or path without a leading slash."
  }
}

variable "resource_suffix" {
  description = "Optional suffix appended as -<suffix> to the default resource names, to install the module more than once in an account and region."
  type        = string
  default     = null

  validation {
    condition     = var.resource_suffix == null || can(regex("^[a-zA-Z0-9]{1,10}$", var.resource_suffix))
    error_message = "resource_suffix must be 1 to 10 letters or digits."
  }
}

variable "tags" {
  description = "Tags to apply to every resource the module creates."
  type        = map(string)
  default     = {}
}
