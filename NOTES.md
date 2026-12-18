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


## Listing active resources 
```shell
# one-time: create an index (do this in every region you use)
aws resource-explorer-2 create-index --region us-east-1

# verify it reaches ACTIVE, then grab the default view
aws resource-explorer-2 get-default-view --region us-east-1

# now search: all resources in the region
aws resource-explorer-2 search --region us-east-1 \
  --query-string "region:us-east-1" --output json \
  | jq -r '.Resources[] | [.Service, .ResourceType, .Region, .Arn] | @tsv'

# narrow by service / type / tag
aws resource-explorer-2 search --region us-east-1 --query-string "service:ec2 resourcetype:AWS::EC2::Instance"
aws resource-explorer-2 search --region us-east-1 --query-string "tag:Environment=prod"
```