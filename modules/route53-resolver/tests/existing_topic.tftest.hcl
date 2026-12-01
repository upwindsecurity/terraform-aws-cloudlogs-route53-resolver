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

run "existing_topic_is_only_subscribed" {
  command = apply

  variables {
    sns_topic_arn = "arn:aws:sns:us-east-1:111111111111:existing"
  }

  assert {
    condition     = length(aws_sns_topic.this) == 0 && length(aws_sns_topic_policy.this) == 0
    error_message = "No topic or topic policy may be created for an existing topic"
  }

  assert {
    condition     = aws_sns_topic_subscription.this.topic_arn == "arn:aws:sns:us-east-1:111111111111:existing"
    error_message = "The queue must subscribe to the existing topic"
  }

  assert {
    condition     = jsondecode(aws_sqs_queue_policy.this.policy).Statement[0].Condition.ArnEquals["aws:SourceArn"] == "arn:aws:sns:us-east-1:111111111111:existing"
    error_message = "Only the existing topic may send to the queue"
  }

  assert {
    condition     = output.sns_topic_name == "existing"
    error_message = "sns_topic_name must be the existing topic's name"
  }
}
