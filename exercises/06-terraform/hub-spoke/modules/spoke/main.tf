resource "azurerm_virtual_network" "spoke" {
  name                = var.name
  location            = var.location
  resource_group_name = var.resource_group_name
  address_space       = [var.address_space]
  tags                = var.tags
}

resource "azurerm_subnet" "workload" {
  name                 = "workload"
  resource_group_name  = var.resource_group_name
  virtual_network_name = azurerm_virtual_network.spoke.name
  address_prefixes     = [cidrsubnet(var.address_space, 2, 0)]
}

# ── Peering: spoke → hub ───────────────────────────────────────────────────────
resource "azurerm_virtual_network_peering" "spoke_to_hub" {
  name                      = "${var.name}-to-hub"
  resource_group_name       = var.resource_group_name
  virtual_network_name      = azurerm_virtual_network.spoke.name
  remote_virtual_network_id = var.hub_vnet_id

  allow_forwarded_traffic   = true   # accept traffic forwarded via NVA/firewall
  allow_gateway_transit     = false
  use_remote_gateways       = false  # set to true if hub has a VPN/ER gateway
}

# ── Peering: hub → spoke (must be created from hub's perspective) ──────────────
resource "azurerm_virtual_network_peering" "hub_to_spoke" {
  name                      = "hub-to-${var.name}"
  resource_group_name       = var.hub_resource_group_name
  virtual_network_name      = var.hub_vnet_name
  remote_virtual_network_id = azurerm_virtual_network.spoke.id

  allow_forwarded_traffic   = true
  allow_gateway_transit     = false  # set to true to allow spoke to use hub gateway
  use_remote_gateways       = false
}
