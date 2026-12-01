# Upwind AWS Route53 Resolver Cloud Logs

Terraform modules that send AWS Route53 Resolver query logs to
[Upwind](https://www.upwind.io).

## Modules

- [modules/route53-resolver](./modules/route53-resolver/): connects an S3
  bucket that receives Route53 Resolver query logs to Upwind through an SNS
  topic and an SQS queue that Upwind reads with an IAM role.

## Usage

```hcl
module "upwind_route53_resolver" {
  source = "upwindsecurity/cloudlogs-route53-resolver/aws//modules/route53-resolver"

  external_id   = "your-external-id"
  s3_bucket_arn = "arn:aws:s3:::your-query-logs-bucket"

  eventbridge_create_rule = true
}
```

See the [module README](./modules/route53-resolver/README.md) for
prerequisites, inputs and outputs.

## Examples

- [examples/route53-resolver-eventbridge](./examples/route53-resolver-eventbridge/):
  forward the bucket's query log files through an EventBridge rule
- [examples/route53-resolver-existing-sns](./examples/route53-resolver-existing-sns/):
  use an SNS topic that already receives the bucket's events
- [examples/route53-resolver-kms](./examples/route53-resolver-kms/): connect a
  bucket encrypted with a customer-managed KMS key

## Contributing

See [CONTRIBUTING.md](./CONTRIBUTING.md). For bug reports and feature
requests, use
[GitHub Issues](https://github.com/upwindsecurity/terraform-aws-cloudlogs-route53-resolver/issues).

## Versioning

Releases follow [Semantic Versioning](https://semver.org/). See the
[tags on this repository](https://github.com/upwindsecurity/terraform-aws-cloudlogs-route53-resolver/tags).

## License

Apache License 2.0. See [LICENSE](LICENSE).
