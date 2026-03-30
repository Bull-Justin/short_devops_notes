output "vnet_id" {
  value       = azurerm_virtual_network.spoke.id
  description = "Resource ID of the spoke VNet"
}

output "vnet_name" {
  value       = azurerm_virtual_network.spoke.name
  description = "Name of the spoke VNet"
}

output "workload_subnet_id" {
  value       = azurerm_subnet.workload.id
  description = "Resource ID of the workload subnet"
}
