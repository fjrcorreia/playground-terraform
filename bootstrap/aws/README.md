# Persistent Terraform state

Run these commands from the repository root with Terraform 1.10 or later.
Use the default Terraform workspace. Keep this directory out of session teardown.
S3 storage, retained versions and requests can incur charges even between sessions.

## First creation only

Skip to Existing bucket after a successful migration. If setup was interrupted,
keep the local state and check both locations before resuming. Never initialize
an empty replacement state over an existing deployment.

```bash
export AWS_PROFILE=personal
aws sts get-caller-identity
```

Confirm account 424440124781. If login expired, run
`aws login --profile personal`. The identity needs permission to manage this
bucket and its configuration, list it, read and write state, and read, write
and delete lock objects. A successful identity check alone cannot confirm these.

Temporarily disable the backend for the first local apply only.

```bash
mv bootstrap/aws/backend.tf bootstrap/aws/backend.tf.disabled &&
terraform -chdir=bootstrap/aws init &&
terraform -chdir=bootstrap/aws fmt -check &&
terraform -chdir=bootstrap/aws validate &&
terraform -chdir=bootstrap/aws plan -out=bootstrap.tfplan
```

Expect four additions for one bucket, versioning, encryption and public access
blocking. Stop if anything will be changed or destroyed. The saved plan executes
without another confirmation.

```bash
terraform -chdir=bootstrap/aws apply bootstrap.tfplan
```

If creation fails, keep the local state. Resolve the cause and re-plan locally.
If the name is taken by another account, choose a unique name in state.tf and
both backend configurations before retrying. Never migrate to an unknown bucket.

Wait 15 minutes after first enabling versioning for S3 propagation.
Verify ownership and versioning before copying the state.

```bash
aws s3api get-bucket-versioning --region us-east-1 \
  --bucket playground-terraform-state-424440124781 \
  --expected-bucket-owner 424440124781
```

Continue only if status is Enabled. Restore the backend and answer yes to copy
the local state into the empty remote destination. Stop on any unexpected
existing remote state. Do not use -reconfigure for this migration.

```bash
mv bootstrap/aws/backend.tf.disabled bootstrap/aws/backend.tf &&
terraform -chdir=bootstrap/aws init -migrate-state
```

## Existing bucket

On a fresh clone after migration, leave backend.tf enabled. Set AWS_PROFILE
to personal and initialize both roots.

```bash
terraform -chdir=bootstrap/aws init &&
terraform -chdir=bootstrap/aws state list &&
terraform -chdir=bootstrap/aws plan &&
terraform -chdir=environments/aws/playground init
```

Verify all four bucket resources appear and the bootstrap plan reports no changes.
The playground root only declares its backend. Its state object may be absent
until the first state write. No VPC or EKS resources are defined yet.

Keep local backups private. Commit provider lock files, never state or saved
plans. Version history is retained indefinitely. The lifecycle guard only
applies while its resource block is present. Never run destroy in bootstrap/aws.
Future session teardown targets environments/aws/playground only.
