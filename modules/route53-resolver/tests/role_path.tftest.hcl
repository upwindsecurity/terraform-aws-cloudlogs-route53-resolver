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

run "no_path_by_default" {
  command = plan

  assert {
    condition     = aws_iam_role.upwind.path == "/" && output.iam_role_name == "UpwindRoute53Resolver"
    error_message = "The role must have no path by default, and iam_role_name must be its name"
  }
}

run "path_is_set_and_in_the_role_name_output" {
  command = plan

  variables {
    role_path = "/security/vendors/"
  }

  assert {
    condition     = aws_iam_role.upwind.path == "/security/vendors/"
    error_message = "role_path must set the role's path"
  }

  assert {
    condition     = output.iam_role_name == "security/vendors/UpwindRoute53Resolver"
    error_message = "iam_role_name must carry the path without its leading slash, as Upwind takes it"
  }
}

run "path_without_trailing_slash_is_rejected" {
  command = plan

  variables {
    role_path = "/security"
  }

  expect_failures = [var.role_path]
}
