# Upwind Route53 Resolver Terraform module

Connects an existing S3 bucket that receives Route53 Resolver query logs to
Upwind. Upwind reads the DNS queries of the VPCs whose query logging writes
to the bucket, from every account and region that writes there.

- **S3 bucket**: given. Its bucket policy is not changed.
- **SNS topic**: given (`sns_topic_arn`) or created. A created topic is
  connected to the bucket with an S3 bucket notification
  (`s3_create_bucket_notification`) or an EventBridge rule
  (`eventbridge_create_rule`). With neither, connect the bucket to the topic
  yourself.
- **SQS queue**: always created, with a dead-letter queue, and subscribed to
  the topic.
- **KMS keys**: given when the bucket, topic or queue is encrypted. The module
  never creates a key.
- **IAM role**: assumed by Upwind. It can list the bucket, read its query log
  files, consume the queue, and decrypt with the bucket and queue keys. It has
  no SNS access.

After `terraform apply`, create the integration in the Upwind console with the
outputs `s3_bucket_name`, `sns_topic_name`, `sqs_queue_name` and
`iam_role_name`.

## Usage

```hcl
module "upwind_route53_resolver" {
  source = "upwindsecurity/cloudlogs-route53-resolver/aws//modules/route53-resolver"

  external_id               = "your-external-id"
  upwind_trusted_account_id = "your-upwind-trusted-account-id"
  s3_bucket_arn             = "arn:aws:s3:::your-query-logs-bucket"

  eventbridge_create_rule = true
  # s3_key_prefix         = "dns-logs"   # when query logging writes under a folder
}
```

## Values from Upwind

Two inputs come from Upwind, not from your account:

- `external_id`: use the one the Upwind console shows, or generate a random
  value (for example with `uuidgen`) and send the same value when you create
  the integration in Upwind. Don't use a guessable value such as your account
  ID.
- `upwind_trusted_account_id`: the Upwind AWS account allowed to assume the
  IAM role. Keep the default, `340457201789`, for Upwind SaaS in every region.
  Only a dedicated Upwind deployment uses another account; the Upwind console
  shows it.

## Notes

- Resources are named `UpwindRoute53Resolver` (the dead-letter queue
  `UpwindRoute53Resolver-dlq`). Set `resource_suffix` to install the module
  more than once in an account and region, or set the names one by one.
- Run the module in the account and region of the bucket. S3 can only notify
  an SNS topic in its own region, and Upwind looks for the topic in the
  onboarded account. An existing `sns_topic_arn` must be in that account and
  region too.
- If query logging writes under a prefix (`arn:aws:s3:::<bucket>/<prefix>`),
  set `s3_key_prefix`. Only `[<prefix>/]AWSLogs/*/vpcdnsquerylogs/*.log.gz`
  files reach the queue through EventBridge, and the role can only read those
  files. An S3 bucket notification can only filter on `[<prefix>/]AWSLogs/`
  and `.log.gz`; Upwind drops the other files.
- `s3_create_bucket_notification` replaces the bucket's existing notification
  configuration. If the bucket's notifications are in use, set
  `eventbridge_create_rule = true` and turn on EventBridge notifications for
  the bucket, or give an existing `sns_topic_arn`.
- An existing `sns_topic_arn` is only subscribed to: if it does not receive
  the bucket's object-created events yet, allow `s3.amazonaws.com` to
  `sns:Publish` in its policy and add the bucket notification yourself.
- The role's `kms:Decrypt` permission is not enough if a key policy doesn't
  allow the role, or delegate to IAM. For a created topic or queue encrypted
  with a customer-managed key, the key policy must also let S3, EventBridge
  and SNS use the key.
- AWS-managed keys: the `aws/s3` bucket key works without `s3_kms_key_arn`.
  The `aws/sns` key does not work for the topic: S3 and EventBridge cannot
  publish to a topic encrypted with it.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
|------|---------|
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9, < 2.0 |
| <a name="requirement_aws"></a> [aws](#requirement\_aws) | >= 5.0, < 7.0 |

## Providers

| Name | Version |
|------|---------|
| <a name="provider_aws"></a> [aws](#provider\_aws) | >= 5.0, < 7.0 |

## Resources

| Name | Type |
|------|------|
| [aws_cloudwatch_event_rule.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_rule) | resource |
| [aws_cloudwatch_event_target.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/cloudwatch_event_target) | resource |
| [aws_iam_role.upwind](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role) | resource |
| [aws_iam_role_policy.upwind](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/iam_role_policy) | resource |
| [aws_s3_bucket_notification.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/s3_bucket_notification) | resource |
| [aws_sns_topic.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic) | resource |
| [aws_sns_topic_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_policy) | resource |
| [aws_sns_topic_subscription.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sns_topic_subscription) | resource |
| [aws_sqs_queue.dlq](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sqs_queue) | resource |
| [aws_sqs_queue.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sqs_queue) | resource |
| [aws_sqs_queue_policy.this](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/resources/sqs_queue_policy) | resource |
| [aws_caller_identity.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/caller_identity) | data source |
| [aws_partition.current](https://registry.terraform.io/providers/hashicorp/aws/latest/docs/data-sources/partition) | data source |

## Inputs

| Name | Description | Type | Default | Required |
|------|-------------|------|---------|:--------:|
| <a name="input_eventbridge_create_rule"></a> [eventbridge\_create\_rule](#input\_eventbridge\_create\_rule) | Send the bucket's new query log files to the created SNS topic through an EventBridge rule. The bucket must have EventBridge notifications turned on. Needs a created topic, and cannot be set with s3\_create\_bucket\_notification. | `bool` | `false` | no |
| <a name="input_eventbridge_rule_description"></a> [eventbridge\_rule\_description](#input\_eventbridge\_rule\_description) | Description of the EventBridge rule. | `string` | `"EventBridge rule for Route53 query log files created in S3"` | no |
| <a name="input_eventbridge_rule_name"></a> [eventbridge\_rule\_name](#input\_eventbridge\_rule\_name) | Name of the EventBridge rule. Defaults to UpwindRoute53Resolver, or UpwindRoute53Resolver-<resource\_suffix>. | `string` | `null` | no |
| <a name="input_external_id"></a> [external\_id](#input\_external\_id) | External ID that Upwind must pass to assume the IAM role. Use the one the Upwind console shows. | `string` | n/a | yes |
| <a name="input_permissions_boundary"></a> [permissions\_boundary](#input\_permissions\_boundary) | Existing IAM permissions boundary policy to attach to the IAM role: its ARN, or its name (with any path, no leading slash) in the provider's account. Leave null for no boundary. | `string` | `null` | no |
| <a name="input_resource_suffix"></a> [resource\_suffix](#input\_resource\_suffix) | Optional suffix appended as -<suffix> to the default resource names, to install the module more than once in an account and region. | `string` | `null` | no |
| <a name="input_role_inline_policy_name"></a> [role\_inline\_policy\_name](#input\_role\_inline\_policy\_name) | Name of the IAM role's inline policy. | `string` | `"Route53ResolverQueryLogsAccessPolicy"` | no |
| <a name="input_role_name"></a> [role\_name](#input\_role\_name) | Name of the IAM role Upwind assumes. Defaults to UpwindRoute53Resolver, or UpwindRoute53Resolver-<resource\_suffix>. | `string` | `null` | no |
| <a name="input_role_path"></a> [role\_path](#input\_role\_path) | IAM path of the role, starting and ending with a slash (e.g. /security/). With a path, give Upwind the iam\_role\_name output, which includes it. | `string` | `"/"` | no |
| <a name="input_s3_bucket_arn"></a> [s3\_bucket\_arn](#input\_s3\_bucket\_arn) | ARN of the existing S3 bucket that the Route53 Resolver query logging configurations write to. It must be in the provider's account and region. | `string` | n/a | yes |
| <a name="input_s3_create_bucket_notification"></a> [s3\_create\_bucket\_notification](#input\_s3\_create\_bucket\_notification) | Send the bucket's new query log files to the created SNS topic with an S3 bucket notification. This replaces the bucket's existing notification configuration; use eventbridge\_create\_rule if it is in use. Needs a created topic, and cannot be set with eventbridge\_create\_rule. | `bool` | `false` | no |
| <a name="input_s3_key_prefix"></a> [s3\_key\_prefix](#input\_s3\_key\_prefix) | Prefix (folder) the query logging configurations write under in the bucket, without leading or trailing slash. Leave null when they write to the bucket root, under AWSLogs/. | `string` | `null` | no |
| <a name="input_s3_kms_key_arn"></a> [s3\_kms\_key\_arn](#input\_s3\_kms\_key\_arn) | ARN of the customer-managed KMS key that encrypts the bucket. The IAM role gets kms:Decrypt on it; the key policy must allow the role, or delegate to IAM. Not needed for the AWS-managed aws/s3 key. | `string` | `null` | no |
| <a name="input_sns_kms_key_arn"></a> [sns\_kms\_key\_arn](#input\_sns\_kms\_key\_arn) | ARN of the customer-managed KMS key that encrypts the created SNS topic. The key policy must allow s3.amazonaws.com (or events.amazonaws.com with eventbridge\_create\_rule) kms:GenerateDataKey* and kms:Decrypt. The AWS-managed aws/sns key does not work. | `string` | `null` | no |
| <a name="input_sns_topic_arn"></a> [sns\_topic\_arn](#input\_sns\_topic\_arn) | ARN of an existing SNS topic to subscribe the queue to, in the bucket's account and region. The module does not change its policy or the bucket's notifications. Leave null to create a topic. | `string` | `null` | no |
| <a name="input_sns_topic_name"></a> [sns\_topic\_name](#input\_sns\_topic\_name) | Name of the created SNS topic. Cannot be set with sns\_topic\_arn. Defaults to UpwindRoute53Resolver, or UpwindRoute53Resolver-<resource\_suffix>. | `string` | `null` | no |
| <a name="input_sqs_dlq_max_receive_count"></a> [sqs\_dlq\_max\_receive\_count](#input\_sqs\_dlq\_max\_receive\_count) | How many times a message is received before it moves to the dead-letter queue. | `number` | `5` | no |
| <a name="input_sqs_kms_key_arn"></a> [sqs\_kms\_key\_arn](#input\_sqs\_kms\_key\_arn) | ARN of the customer-managed KMS key that encrypts the queue and its dead-letter queue. Leave null for SQS-managed encryption. The IAM role gets kms:Decrypt on it; the key policy must allow sns.amazonaws.com kms:GenerateDataKey* and kms:Decrypt, and allow the role or delegate to IAM. | `string` | `null` | no |
| <a name="input_sqs_queue_name"></a> [sqs\_queue\_name](#input\_sqs\_queue\_name) | Name of the SQS queue; the dead-letter queue is <name>-dlq. Defaults to UpwindRoute53Resolver, or UpwindRoute53Resolver-<resource\_suffix>. | `string` | `null` | no |
| <a name="input_sqs_visibility_timeout_seconds"></a> [sqs\_visibility\_timeout\_seconds](#input\_sqs\_visibility\_timeout\_seconds) | How long a received message stays hidden from other consumers, in seconds. | `number` | `300` | no |
| <a name="input_tags"></a> [tags](#input\_tags) | Tags to apply to every resource the module creates. | `map(string)` | `{}` | no |
| <a name="input_upwind_trusted_account_id"></a> [upwind\_trusted\_account\_id](#input\_upwind\_trusted\_account\_id) | Upwind AWS account allowed to assume the IAM role. The Upwind console shows the one for your Upwind region. | `string` | `"340457201789"` | no |

## Outputs

| Name | Description |
|------|-------------|
| <a name="output_eventbridge_rule_arn"></a> [eventbridge\_rule\_arn](#output\_eventbridge\_rule\_arn) | ARN of the EventBridge rule, or null when none is created. |
| <a name="output_eventbridge_rule_name"></a> [eventbridge\_rule\_name](#output\_eventbridge\_rule\_name) | Name of the EventBridge rule, or null when none is created. |
| <a name="output_iam_role_arn"></a> [iam\_role\_arn](#output\_iam\_role\_arn) | ARN of the IAM role Upwind assumes. |
| <a name="output_iam_role_name"></a> [iam\_role\_name](#output\_iam\_role\_name) | Name of the IAM role Upwind assumes, after its path without the leading slash when role\_path is set. Give it to Upwind as the role name. |
| <a name="output_s3_bucket_arn"></a> [s3\_bucket\_arn](#output\_s3\_bucket\_arn) | ARN of the bucket that holds the query logs. |
| <a name="output_s3_bucket_name"></a> [s3\_bucket\_name](#output\_s3\_bucket\_name) | Name of the bucket that holds the query logs. |
| <a name="output_sns_topic_arn"></a> [sns\_topic\_arn](#output\_sns\_topic\_arn) | ARN of the SNS topic that receives the bucket's events (given or created). |
| <a name="output_sns_topic_name"></a> [sns\_topic\_name](#output\_sns\_topic\_name) | Name of the SNS topic that receives the bucket's events. |
| <a name="output_sqs_dlq_arn"></a> [sqs\_dlq\_arn](#output\_sqs\_dlq\_arn) | ARN of the dead-letter queue. |
| <a name="output_sqs_queue_arn"></a> [sqs\_queue\_arn](#output\_sqs\_queue\_arn) | ARN of the SQS queue Upwind reads. |
| <a name="output_sqs_queue_name"></a> [sqs\_queue\_name](#output\_sqs\_queue\_name) | Name of the SQS queue Upwind reads. |
| <a name="output_sqs_queue_url"></a> [sqs\_queue\_url](#output\_sqs\_queue\_url) | URL of the SQS queue Upwind reads. |
<!-- END_TF_DOCS -->
