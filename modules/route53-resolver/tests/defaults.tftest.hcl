mock_provider "aws" {
  mock_data "aws_caller_identity" {
    defaults = {
      account_id = "111111111111"
    }
  }
  mock_data "aws_partition" {
    defaults = {
      partition = "aws"
    }
  }

  mock_resource "aws_sns_topic" {
    defaults = {
      arn = "arn:aws:sns:us-east-1:111111111111:mock-topic"
    }
  }
  mock_resource "aws_sqs_queue" {
    defaults = {
      arn = "arn:aws:sqs:us-east-1:111111111111:mock-queue"
      url = "https://sqs.us-east-1.amazonaws.com/111111111111/mock-queue"
    }
  }
  mock_resource "aws_cloudwatch_event_rule" {
    defaults = {
      arn = "arn:aws:events:us-east-1:111111111111:rule/mock-rule"
    }
  }
  mock_resource "aws_iam_role" {
    defaults = {
      arn = "arn:aws:iam::111111111111:role/mock-role"
    }
  }
}

variables {
  external_id   = "6f1c2d3e-4b5a-6978-8a9b-0c1d2e3f4a5b"
  s3_bucket_arn = "arn:aws:s3:::query-logs"
}

run "default_names" {
  command = plan

  assert {
    condition     = aws_iam_role.upwind.name == "UpwindRoute53Resolver"
    error_message = "The role must default to UpwindRoute53Resolver"
  }

  assert {
    condition     = aws_sns_topic.this[0].name == "UpwindRoute53Resolver"
    error_message = "The topic must default to UpwindRoute53Resolver"
  }

  assert {
    condition     = aws_sqs_queue.this.name == "UpwindRoute53Resolver"
    error_message = "The queue must default to UpwindRoute53Resolver"
  }

  assert {
    condition     = aws_sqs_queue.dlq.name == "UpwindRoute53Resolver-dlq"
    error_message = "The dead-letter queue must be named <queue>-dlq"
  }
}

run "suffix_is_appended" {
  command = plan

  variables {
    resource_suffix = "nofar1"
  }

  assert {
    condition     = aws_iam_role.upwind.name == "UpwindRoute53Resolver-nofar1" && aws_sns_topic.this[0].name == "UpwindRoute53Resolver-nofar1"
    error_message = "resource_suffix must be appended to the default role and topic names"
  }

  assert {
    condition     = aws_sqs_queue.this.name == "UpwindRoute53Resolver-nofar1" && aws_sqs_queue.dlq.name == "UpwindRoute53Resolver-nofar1-dlq"
    error_message = "resource_suffix must be appended to the default queue names"
  }
}

run "supplied_names_win" {
  command = plan

  variables {
    role_name      = "my-role"
    sns_topic_name = "my-topic"
    sqs_queue_name = "my-queue"
  }

  assert {
    condition     = aws_iam_role.upwind.name == "my-role"
    error_message = "role_name must name the role"
  }

  assert {
    condition     = aws_sns_topic.this[0].name == "my-topic"
    error_message = "sns_topic_name must name the topic"
  }

  assert {
    condition     = aws_sqs_queue.this.name == "my-queue" && aws_sqs_queue.dlq.name == "my-queue-dlq"
    error_message = "sqs_queue_name must name the queue and the dead-letter queue"
  }
}

run "bucket_may_publish_to_created_topic" {
  command = apply

  assert {
    condition     = length(aws_cloudwatch_event_rule.this) == 0 && length(aws_s3_bucket_notification.this) == 0
    error_message = "Neither the rule nor the notification may be created by default"
  }

  assert {
    condition = jsondecode(aws_sns_topic_policy.this[0].policy).Statement == [{
      Sid       = "AllowS3BucketToPublish"
      Effect    = "Allow"
      Principal = { Service = "s3.amazonaws.com" }
      Action    = "sns:Publish"
      Resource  = "arn:aws:sns:us-east-1:111111111111:mock-topic"
      Condition = {
        ArnLike      = { "aws:SourceArn" = "arn:aws:s3:::query-logs" }
        StringEquals = { "aws:SourceAccount" = "111111111111" }
      }
    }]
    error_message = "Without a rule, only the bucket may publish to the created topic"
  }

  assert {
    condition     = aws_sns_topic_subscription.this.topic_arn == "arn:aws:sns:us-east-1:111111111111:mock-topic"
    error_message = "The queue must subscribe to the created topic"
  }
}

run "role_reads_query_logs_only" {
  command = apply

  assert {
    condition = jsondecode(aws_iam_role.upwind.assume_role_policy).Statement[0] == {
      Effect    = "Allow"
      Principal = { AWS = "arn:aws:iam::340457201789:root" }
      Action    = "sts:AssumeRole"
      Condition = {
        StringEquals = { "sts:ExternalId" = "6f1c2d3e-4b5a-6978-8a9b-0c1d2e3f4a5b" }
      }
    }
    error_message = "Only the Upwind account may assume the role, with the external ID"
  }

  assert {
    condition = [for statement in jsondecode(aws_iam_role_policy.upwind.policy).Statement : statement.Resource] == [
      "arn:aws:s3:::query-logs",
      "arn:aws:s3:::query-logs/AWSLogs/*/vpcdnsquerylogs/*",
      "arn:aws:sqs:us-east-1:111111111111:mock-queue",
    ]
    error_message = "The role may list the bucket, read query log files only and consume the queue, with no KMS statement"
  }
}

run "queues_use_sqs_managed_encryption" {
  command = plan

  assert {
    condition     = aws_sqs_queue.this.sqs_managed_sse_enabled && aws_sqs_queue.dlq.sqs_managed_sse_enabled
    error_message = "Without sqs_kms_key_arn, both queues must use SQS-managed encryption"
  }

  assert {
    condition     = aws_sqs_queue.dlq.message_retention_seconds == 691200
    error_message = "The dead-letter queue must retain messages for 8 days"
  }
}

run "tags_carry_module_version" {
  command = plan

  variables {
    tags = { team = "dns" }
  }

  assert {
    condition     = aws_sqs_queue.this.tags["team"] == "dns" && startswith(aws_sqs_queue.this.tags["upwind_module_version"], "TF-")
    error_message = "Resources must carry the given tags and the module version"
  }
}

run "govcloud_partition_in_trust" {
  command = apply

  override_data {
    target = data.aws_partition.current
    values = {
      partition = "aws-us-gov"
    }
  }

  variables {
    s3_bucket_arn = "arn:aws-us-gov:s3:::query-logs"
  }

  assert {
    condition     = jsondecode(aws_iam_role.upwind.assume_role_policy).Statement[0].Principal.AWS == "arn:aws-us-gov:iam::340457201789:root"
    error_message = "The trusted account ARN must use the provider's partition"
  }
}

run "private_deployment_trusts_its_account" {
  command = apply

  variables {
    upwind_trusted_account_id = "222222222222"
  }

  assert {
    condition     = jsondecode(aws_iam_role.upwind.assume_role_policy).Statement[0].Principal.AWS == "arn:aws:iam::222222222222:root"
    error_message = "The trust must name the given Upwind account"
  }
}
