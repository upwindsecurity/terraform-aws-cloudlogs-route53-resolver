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

run "notification_filters_query_logs" {
  command = plan

  variables {
    s3_create_bucket_notification = true
  }

  assert {
    condition     = aws_s3_bucket_notification.this[0].bucket == "query-logs"
    error_message = "The notification must be set on the given bucket"
  }

  assert {
    condition     = one(aws_s3_bucket_notification.this[0].topic).filter_prefix == "AWSLogs/" && one(aws_s3_bucket_notification.this[0].topic).filter_suffix == ".log.gz"
    error_message = "The notification must filter on AWSLogs/ and .log.gz"
  }

  assert {
    condition     = length(aws_cloudwatch_event_rule.this) == 0
    error_message = "The notification must not create a rule"
  }
}

run "notification_filters_under_prefix" {
  command = plan

  variables {
    s3_create_bucket_notification = true
    s3_key_prefix                 = "dns/logs"
  }

  assert {
    condition     = one(aws_s3_bucket_notification.this[0].topic).filter_prefix == "dns/logs/AWSLogs/"
    error_message = "The notification must filter on <prefix>/AWSLogs/"
  }
}
