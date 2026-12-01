# EventBridge rule

Connects a bucket that receives Route53 Resolver query logs to Upwind
through an EventBridge rule. The bucket's existing notifications are left as
they are.

After `terraform apply`, turn on EventBridge for the bucket: S3 console >
bucket > Properties > Event notifications > Amazon EventBridge > On.

## Usage

```bash
terraform init
terraform apply \
  -var aws_region=<bucket region> \
  -var external_id=<external ID from the Upwind console> \
  -var upwind_trusted_account_id=<account ID from the Upwind console> \
  -var s3_bucket_arn=arn:aws:s3:::<bucket>
# add -var s3_key_prefix=<folder> when query logging writes under a folder
```

Then create the integration in the Upwind console with the outputs.
