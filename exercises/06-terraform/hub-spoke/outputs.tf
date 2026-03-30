output "hub_vnet_id" {
  value       = module.hub.vnet_id
  description = "Resource ID of the hub VNet"
}

output "spoke_vnet_ids" {
  value       = { for k, v in module.spokes : k => v.vnet_id }
  description = "Map of spoke name → VNet resource ID"
}

output "spoke_subnet_ids" {
  value       = { for k, v in module.spokes : k => v.workload_subnet_id }
  description = "Map of spoke name → workload subnet resource ID"
}
