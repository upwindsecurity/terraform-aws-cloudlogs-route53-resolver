# Contributing

## Reporting Issues

Use the GitHub issue tracker. Include the Terraform and AWS provider versions,
the steps to reproduce, and the expected and actual behavior.

## Development

### Prerequisites

- [Terraform](https://developer.hashicorp.com/terraform/install) >= 1.9
- [terraform-docs](https://terraform-docs.io/)
- [tflint](https://github.com/terraform-linters/tflint)
- [pre-commit](https://pre-commit.com/)

### Setup

```bash
pre-commit install --config .config/.pre-commit-config.yml
pre-commit install --config .config/.pre-commit-config.yml --hook-type commit-msg
```

### Checks

```bash
terraform fmt -recursive modules/ examples/
cd modules/route53-resolver
terraform init -backend=false
terraform validate
terraform test
tflint --init --config ../../.config/.tflint.hcl
tflint --config ../../.config/.tflint.hcl
terraform-docs --config ../../.config/.terraform-docs.yml .
```

The tests in `modules/route53-resolver/tests/` run against a mocked AWS provider and need no
credentials.

## Pull Requests

Pull request titles follow [Conventional Commits](https://www.conventionalcommits.org/),
for example `feat: add an input for the queue retention`. Merging to `main`
releases a new version with semantic-release: `fix` is a patch, `feat` a
minor, and a breaking change a major version.
