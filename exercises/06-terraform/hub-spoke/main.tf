terraform {
  required_version = ">= 1.5.0"
  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.100"
    }
  }
}

provider "azurerm" {
  features {}
  # Authenticate via: az login (local), managed identity (CI/CD), or service principal env vars:
  # ARM_CLIENT_ID, ARM_CLIENT_SECRET, ARM_TENANT_ID, ARM_SUBSCRIPTION_ID
}

locals {
  tags = {
    environment = var.environment
    managed_by  = "terraform"
  }
}

# ── Resource Group ─────────────────────────────────────────────────────────────
resource "azurerm_resource_group" "network" {
  name     = "rg-network-${var.environment}"
  location = var.location
  tags     = local.tags
}

# ── Hub VNet ───────────────────────────────────────────────────────────────────
module "hub" {
  source = "./modules/hub"

  name                = "vnet-hub-${var.environment}"
  location            = var.location
  resource_group_name = azurerm_resource_group.network.name
  address_space       = "10.0.0.0/16"
  tags                = local.tags
}

# ── Spoke VNets ────────────────────────────────────────────────────────────────
# for_each over a map: adding or removing a spoke only affects that one spoke
module "spokes" {
  source   = "./modules/spoke"
  for_each = var.spokes

  name                    = "vnet-spoke-${each.key}-${var.environment}"
  location                = var.location
  resource_group_name     = azurerm_resource_group.network.name
  address_space           = each.value.address_space
  hub_vnet_id             = module.hub.vnet_id
  hub_vnet_name           = module.hub.vnet_name
  hub_resource_group_name = azurerm_resource_group.network.name
  tags                    = merge(local.tags, { workload = each.key })
}
