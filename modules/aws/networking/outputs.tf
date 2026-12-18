output "network" {
  description = "Subnet IDs follow the configured zone order."

  value = {
    vpc_id             = aws_vpc.this.id
    cidr               = aws_vpc.this.cidr_block
    public_subnet_ids  = [for id in var.zone_ids : aws_subnet.public[id].id]
    private_subnet_ids = [for id in var.zone_ids : aws_subnet.private[id].id]
    private_table_id   = aws_route_table.private.id
  }
}
