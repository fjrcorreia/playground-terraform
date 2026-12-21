# The endpoint changes even if the cluster is recreated with the same name.
output "cluster_endpoint" {
  value = aws_eks_cluster.this.endpoint
}
