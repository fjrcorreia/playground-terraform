# Playground with Terraform


## Initial Steps
 - [Install Terraform](https://releases.hashicorp.com/terraform/1.17.3/terraform_1.17.3_darwin_arm64.zip)
 - [Install AWSCLI](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html)
 - [Install AWSCLI Package](https://awscli.amazonaws.com/AWSCLIV2.pkg)


 - [AWS Console set a budget](https://us-east-1.console.aws.amazon.com/costmanagement/home?region=us-east-1#/budgets/overview)
 - [AWS IAM Account](https://us-east-1.console.aws.amazon.com/iam?region=us-east-1)



```shell
$ aws login --profile personal

## Verify authentication
$ aws sts get-caller-identity --profile personal


## Setup Profile (One Time)
$ aws configure set region us-east-1 --profile personal
$ aws configure set output yaml --profile personal


# Load AWS Config for K8S
$ aws eks update-kubeconfig --region us-east-1 --name playground --alias playground --kubeconfig "$KUBECONFIG"

export FLUX_GIT_SECRET_ID=playground/flux/deploy-key
aws secretsmanager create-secret \
  --name "$FLUX_GIT_SECRET_ID" \
  --description "SSH deploy key for FluxCD playground" \
  --secret-string "file://$HOME/.ssh/cloud/aws-flux_rsa" \
  --tags \
    Key=Project,Value=playground-terraform \
    Key=Environment,Value=bootstrap \
    Key=Purpose,Value=flux-git-authentication
```


## Flux
 - [Releases](https://github.com/fluxcd/flux2/releases)
 - [Flux :: Guides](https://fluxcd.io/flux/guides/)

```shell
# Flux Initial Bootstrap on the cluster
flux bootstrap git \
  --context=playground \
  --url=ssh://git@github.com/fjrcorreia/playground-flux.git \
  --branch=aws-eks-cluster \
  --private-key-file="$HOME/.ssh/cloud/aws-flux_rsa" \
  --namespace=flux-system \
  --interval=1m \
  --path=cluster
```



## References
 - [GitHub :: Kubernetes](https://github.com/kubernetes/kubernetes)