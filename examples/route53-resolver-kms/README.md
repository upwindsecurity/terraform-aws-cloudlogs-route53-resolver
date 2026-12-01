# Customer-managed KMS key

Connects a bucket encrypted with a customer-managed KMS key to Upwind, with
an S3 bucket notification. The same key encrypts the created topic and
queues, and the Upwind role gets `kms:Decrypt` on it.

The module never creates or changes a key. The key policy must allow:

- `s3.amazonaws.com` and `sns.amazonaws.com` to `kms:GenerateDataKey*` and
  `kms:Decrypt`, so the bucket can publish to the topic and the topic can
  deliver to the queue.
- The Upwind role to decrypt, or delegate to IAM (the account root
  statement).

The bucket notification replaces the bucket's existing notification
configuration; if it is in use, see the [route53-resolver-eventbridge](../route53-resolver-eventbridge) example.

## Usage

```bash
terraform init
terraform apply \
  -var aws_region=<bucket region> \
  -var external_id=<external ID from the Upwind console> \
  -var upwind_trusted_account_id=<account ID from the Upwind console> \
  -var s3_bucket_arn=arn:aws:s3:::<bucket> \
  -var kms_key_arn=<key ARN>
```

Then create the integration in the Upwind console with the outputs.
