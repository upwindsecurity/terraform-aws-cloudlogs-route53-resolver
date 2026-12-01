# Existing SNS topic

Connects a bucket that receives Route53 Resolver query logs to Upwind
through an SNS topic you already have, in the bucket's account and region.
The module only subscribes its queue to the topic.

If the topic doesn't receive the bucket's events yet, allow
`s3.amazonaws.com` to `sns:Publish` in the topic policy, then add an event
notification on the bucket: event type `s3:ObjectCreated:*`, prefix
`AWSLogs/`, suffix `.log.gz`, destination the topic.

## Usage

```bash
terraform init
terraform apply \
  -var aws_region=<bucket region> \
  -var external_id=<external ID from the Upwind console> \
  -var upwind_trusted_account_id=<account ID from the Upwind console> \
  -var s3_bucket_arn=arn:aws:s3:::<bucket> \
  -var sns_topic_arn=<topic ARN>
```

Then create the integration in the Upwind console with the outputs.
