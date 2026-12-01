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

run "eventbridge_with_prefix" {
  command = apply

  variables {
    eventbridge_create_rule = true
    s3_key_prefix           = "dns/logs"
  }

  assert {
    condition = jsondecode(aws_cloudwatch_event_rule.this[0].event_pattern) == {
      source        = ["aws.s3"]
      "detail-type" = ["Object Created"]
      detail = {
        bucket = { name = ["query-logs"] }
        object = { key = [{ wildcard = "dns/logs/AWSLogs/*/vpcdnsquerylogs/*.log.gz" }] }
      }
    }
    error_message = "The rule must forward only query log files under the prefix"
  }

  assert {
    condition     = aws_cloudwatch_event_target.this[0].arn == "arn:aws:sns:us-east-1:111111111111:mock-topic"
    error_message = "The rule must target the created topic"
  }

  assert {
    condition = jsondecode(aws_sns_topic_policy.this[0].policy).Statement == [{
      Sid       = "AllowEventBridgeToPublish"
      Effect    = "Allow"
      Principal = { Service = "events.amazonaws.com" }
      Action    = "sns:Publish"
      Resource  = "arn:aws:sns:us-east-1:111111111111:mock-topic"
      Condition = { ArnEquals = { "aws:SourceArn" = "arn:aws:events:us-east-1:111111111111:rule/mock-rule" } }
    }]
    error_message = "With the rule, only the rule may publish to the topic"
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.upwind.policy).Statement[1].Resource == "arn:aws:s3:::query-logs/dns/logs/AWSLogs/*/vpcdnsquerylogs/*"
    error_message = "The role may only read query log files under the prefix"
  }

  assert {
    condition     = length(aws_s3_bucket_notification.this) == 0
    error_message = "The rule must not create a bucket notification"
  }

  assert {
    condition     = output.eventbridge_rule_arn == "arn:aws:events:us-east-1:111111111111:rule/mock-rule"
    error_message = "eventbridge_rule_arn must be the created rule"
  }
}
