terraform {
  required_version = ">= 1.9, < 2.0"

  required_providers {
    # Upper bounds are deliberate: a new provider major must be tested against
    # this module before customers get it.
    aws = {
      source  = "hashicorp/aws"
      version = ">= 5.0, < 7.0"
    }
  }
}
