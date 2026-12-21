# Flux on playground EKS

Terraform lives in fjrcorreia/playground-terraform on develop.
Flux reads fjrcorreia/playground-flux on aws-eks-cluster over SSH.
Push the manifests to the repository root on the Flux branch before
running make up. Use the separate marker patch only for an empty root.
The existing Makefile runs the installer through Terraform.

## One-time prerequisites

- Register the matching public key as a read-only deploy key on
  fjrcorreia/playground-flux. Allow outbound TCP 22 to GitHub.
- The existing us-east-1 secret playground/flux/deploy-key must hold the raw,
  multiline, unencrypted OpenSSH or PEM key in SecretString. To change the
  name set TF_VAR_flux_secret_id. Do not pass a private key to Terraform.
- Use the personal AWS profile and the EKS creator identity. Allow
  secretsmanager:DescribeSecret and secretsmanager:GetSecretValue for this
  secret, plus kms:Decrypt if using a customer-managed KMS key. Neither the
  worker role nor the Flux pods need Secrets Manager access.
- Install AWS CLI v2, kubectl, Flux CLI, jq and ssh-keygen on the Terraform
  runner. Use a Flux CLI compatible with Kubernetes 1.35 and keep its version
  consistent across sessions. Disable AWS CLI history and debug logging.
- Verify your existing operator_ipv4 setting still matches your egress IP.

## Session

From the repository root, run make check, make plan and make up with
AWS_PROFILE=personal exported. The plan reads only secret metadata.
The terraform_data.flux create step runs flux/install.sh locally after
the managed node group has been created. It verifies the API endpoint,
installs Flux, writes a Kubernetes Secret and waits for Git reconciliation.
The temporary kubeconfig is isolated from other contexts. To inspect GitOps
afterwards, configure kubectl as in EKS.md and run:

```bash
flux --context playground get all -n flux-system
kubectl --context playground -n playground get configmaps
```

The service account for Git reconciliation can manage ConfigMaps in the
playground namespace only. Expand it deliberately before adding workloads.
The GitHub Ed25519 host key comes from GitHub's published SSH key fingerprints.
Do not replace it with an unverified ssh-keyscan result.

## Recovery, rotation and teardown

Git changes reconcile automatically. The local installer runs on resource
creation, cluster endpoint replacement or changes to its bootstrap files or
secret ARN. Terraform does not track per-object drift or changes to the secret
value. After a key rotation or manual Flux removal, rerun the installer with:

```bash
terraform -chdir=environments/aws/playground apply -replace=terraform_data.flux
```

Review the plan before accepting. A failed provisioner generally retries on
the next make up. EKS stays billable if setup fails. Run make down and
make verify-down at session end. The marker creates no external resources.
The cluster-local Secret vanishes with EKS. The original AWS secret and
bootstrap bucket persist. Principals with access to the Kubernetes Secret
can read the key.
