# AWS Stuff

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
```