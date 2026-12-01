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

run "prefix_with_leading_slash_is_rejected" {
  command = plan

  variables {
    s3_key_prefix = "/dns"
  }

  expect_failures = [var.s3_key_prefix]
}

run "prefix_with_empty_segment_is_rejected" {
  command = plan

  variables {
    s3_key_prefix = "dns//logs"
  }

  expect_failures = [var.s3_key_prefix]
}

run "prefix_with_space_is_rejected" {
  command = plan

  variables {
    s3_key_prefix = "dns logs"
  }

  expect_failures = [var.s3_key_prefix]
}

run "short_trusted_account_id_is_rejected" {
  command = plan

  variables {
    upwind_trusted_account_id = "12345"
  }

  expect_failures = [var.upwind_trusted_account_id]
}

run "external_id_with_space_is_rejected" {
  command = plan

  variables {
    external_id = "not valid"
  }

  expect_failures = [var.external_id]
}

run "kms_alias_is_rejected" {
  command = plan

  variables {
    s3_kms_key_arn = "arn:aws:kms:us-east-1:111111111111:alias/logs"
  }

  expect_failures = [var.s3_kms_key_arn]
}

run "both_flags_are_rejected" {
  command = plan

  variables {
    s3_create_bucket_notification = true
    eventbridge_create_rule       = true
  }

  expect_failures = [aws_sns_topic_subscription.this]
}

run "existing_topic_with_rule_is_rejected" {
  command = plan

  variables {
    sns_topic_arn           = "arn:aws:sns:us-east-1:111111111111:existing"
    eventbridge_create_rule = true
  }

  expect_failures = [aws_sns_topic_subscription.this]
}

run "existing_topic_with_notification_is_rejected" {
  command = plan

  variables {
    sns_topic_arn                 = "arn:aws:sns:us-east-1:111111111111:existing"
    s3_create_bucket_notification = true
  }

  expect_failures = [aws_sns_topic_subscription.this]
}

run "existing_topic_with_name_is_rejected" {
  command = plan

  variables {
    sns_topic_arn  = "arn:aws:sns:us-east-1:111111111111:existing"
    sns_topic_name = "new-topic"
  }

  expect_failures = [aws_sns_topic_subscription.this]
}

run "suffix_with_dash_is_rejected" {
  command = plan

  variables {
    resource_suffix = "no-far"
  }

  expect_failures = [var.resource_suffix]
}

run "trusted_role_arn_instead_of_account_id_is_rejected" {
  command = plan

  variables {
    upwind_trusted_account_id = "arn:aws:iam::340457201789:role/upwind"
  }

  expect_failures = [var.upwind_trusted_account_id]
}
