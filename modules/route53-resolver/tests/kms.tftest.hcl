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

run "customer_managed_keys" {
  command = apply

  variables {
    s3_create_bucket_notification = true
    s3_kms_key_arn                = "arn:aws:kms:us-east-1:111111111111:key/bucket"
    sns_kms_key_arn               = "arn:aws:kms:us-east-1:111111111111:key/topic"
    sqs_kms_key_arn               = "arn:aws:kms:us-east-1:111111111111:key/queue"
  }

  assert {
    condition = jsondecode(aws_iam_role_policy.upwind.policy).Statement[3] == {
      Sid    = "DecryptBucketAndQueue"
      Effect = "Allow"
      Action = ["kms:Decrypt"]
      Resource = [
        "arn:aws:kms:us-east-1:111111111111:key/bucket",
        "arn:aws:kms:us-east-1:111111111111:key/queue",
      ]
    }
    error_message = "The role may decrypt with the bucket and queue keys only"
  }

  assert {
    condition     = aws_sns_topic.this[0].kms_master_key_id == "arn:aws:kms:us-east-1:111111111111:key/topic"
    error_message = "The topic must use sns_kms_key_arn"
  }

  assert {
    condition     = aws_sqs_queue.this.kms_master_key_id == "arn:aws:kms:us-east-1:111111111111:key/queue" && aws_sqs_queue.dlq.kms_master_key_id == "arn:aws:kms:us-east-1:111111111111:key/queue"
    error_message = "Both queues must use sqs_kms_key_arn"
  }
}

run "one_key_for_bucket_and_queue" {
  command = apply

  variables {
    s3_kms_key_arn  = "arn:aws:kms:us-east-1:111111111111:key/shared"
    sqs_kms_key_arn = "arn:aws:kms:us-east-1:111111111111:key/shared"
  }

  assert {
    condition     = jsondecode(aws_iam_role_policy.upwind.policy).Statement[3].Resource == ["arn:aws:kms:us-east-1:111111111111:key/shared"]
    error_message = "A key shared by the bucket and the queue must be listed once"
  }
}
