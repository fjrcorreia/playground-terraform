# Single-worker EKS session

 - [GitHub :: Kubernetes](https://github.com/kubernetes/kubernetes)


Run from the repository root. Use the same personal IAM identity throughout.
The cluster creator receives Kubernetes administrator access. The public API
allows one IPv4 /32. Private endpoint access lets the worker join independently.
The public subnets assign IPv4 addresses to instances. Avoid launching unrelated
instances there. No SSH key or SSH ingress rule is added. The worker role
includes VPC CNI permissions for this lab. Use dedicated CNI credentials before
allowing untrusted workloads. The single worker provides no redundancy.

## Before provisioning

Check your network or VPN exit address, then set the ignored local input file.
Keep it until teardown. Update the address and run make up again if you change
networks. The address lookup sends a request to AWS Check IP.

```bash
export AWS_PROFILE=personal
ip=$(curl -4fsS https://checkip.amazonaws.com) &&
  printf 'operator_ipv4 = "%s"\n' "$ip" > environments/aws/playground/operator.auto.tfvars
make check && make plan
```

Check the proposed CIDR and costs before make up. From empty state expect
21 additions. The cluster, worker, disk and public IPv4 incur charges.
Creating resources may require the paid AWS account plan and permission to
create service-linked roles. Keep the bootstrap root separate.

## Session

```bash
make up && make verify-up
export KUBECONFIG="$PWD/environments/aws/playground/.terraform/playground.kubeconfig"
aws eks update-kubeconfig --region us-east-1 --name playground --alias playground --kubeconfig "$KUBECONFIG" &&
  kubectl --context playground get nodes -o wide
```

Expect one Ready worker. Check system pods with kubectl before adding workloads.
The kubeconfig is isolated from other contexts. Regenerate it after each rebuild.
If creation fails, use make status and clean up partial resources before leaving.

## End session

Remove any Kubernetes resources that provision external AWS infrastructure
before destroying the cluster. Run the following even after a failed experiment.

```bash
make down && make verify-down
unset KUBECONFIG
```

Verification checks the named cluster, two Terraform-managed IAM roles, tagged
network, Terraform state and S3 metadata. It does not inventory all AWS charges.
AWS-managed service-linked roles can persist. There is no automatic shutdown.
