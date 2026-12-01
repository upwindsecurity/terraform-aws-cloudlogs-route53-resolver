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

run "no_boundary_by_default" {
  command = plan

  assert {
    condition     = aws_iam_role.upwind.permissions_boundary == null
    error_message = "The role must have no permissions boundary by default"
  }
}

run "boundary_name_becomes_an_arn_in_the_account" {
  command = plan

  variables {
    permissions_boundary = "boundaries/UpwindBoundary"
  }

  assert {
    condition     = aws_iam_role.upwind.permissions_boundary == "arn:aws:iam::111111111111:policy/boundaries/UpwindBoundary"
    error_message = "A boundary name must become a policy ARN in the provider's account"
  }
}

run "boundary_arn_is_kept" {
  command = plan

  variables {
    permissions_boundary = "arn:aws:iam::222222222222:policy/UpwindBoundary"
  }

  assert {
    condition     = aws_iam_role.upwind.permissions_boundary == "arn:aws:iam::222222222222:policy/UpwindBoundary"
    error_message = "A boundary ARN must be used as given"
  }
}

run "boundary_with_leading_slash_is_rejected" {
  command = plan

  variables {
    permissions_boundary = "/UpwindBoundary"
  }

  expect_failures = [var.permissions_boundary]
}
