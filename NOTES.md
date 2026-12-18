```shell
## 
terraform init
## Validates Formatting conventions for terraform files
terraform fmt -check
## Validates id the 
terraform validate
terraform plan


# Respects locked provider versions
terraform init	
# Updates providers within version constraints
terraform init -upgrade	
# Prevents lock file modifications
terraform init -lockfile=readonly	


## using local state to create the remote state
mv backend.tf backend.tf.disabled
terraform plan -out=bootstrap.tfplan
terraform apply bootstrap.tfplan
## Migrate state to remote S3 Bucket
mv backend.tf.disabled backend.tf

aws s3 ls   s3://playground-terraform-state-424440124781/   --recursive

aws s3api get-bucket-versioning \
  --bucket playground-terraform-state-424440124781 \
  --expected-bucket-owner 424440124781
```

```shell

make help
make init
make check
make plan
make status
```