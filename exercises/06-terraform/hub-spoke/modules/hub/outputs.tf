output "vnet_id" {
  value       = azurerm_virtual_network.hub.id
  description = "Resource ID of the hub VNet"
}

output "vnet_name" {
  value       = azurerm_virtual_network.hub.name
  description = "Name of the hub VNet"
}

output "firewall_subnet_id" {
  value       = azurerm_subnet.firewall.id
  description = "Resource ID of AzureFirewallSubnet"
}

output "gateway_subnet_id" {
  value       = azurerm_subnet.gateway.id
  description = "Resource ID of GatewaySubnet"
}
