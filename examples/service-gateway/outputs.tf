output "vcn_id" {
  description = "The OCID of the VCN"
  value       = module.vcn.vcn_id
}

output "vcn_cidr_block" {
  description = "The primary CIDR block of the VCN"
  value       = module.vcn.vcn_cidr_block
}

output "private_subnets" {
  description = "List of OCIDs of private subnets"
  value       = module.vcn.private_subnets
}

output "private_subnets_cidr_blocks" {
  description = "List of CIDR blocks of private subnets"
  value       = module.vcn.private_subnets_cidr_blocks
}

output "database_subnets" {
  description = "List of OCIDs of database subnets"
  value       = module.vcn.database_subnets
}

output "database_subnets_cidr_blocks" {
  description = "List of CIDR blocks of database subnets"
  value       = module.vcn.database_subnets_cidr_blocks
}

output "private_route_table_ids" {
  description = "The OCIDs of the private route tables"
  value       = module.vcn.private_route_table_ids
}

output "database_route_table_ids" {
  description = "List of OCIDs of the dedicated database route tables"
  value       = module.vcn.database_route_table_ids
}

output "service_gateway_id" {
  description = "The OCID of the Service Gateway"
  value       = module.vcn.service_gateway_id
}
