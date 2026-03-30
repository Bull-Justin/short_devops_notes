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
}

resource "azurerm_resource_group" "vms" {
  name     = "rg-vms-demo"
  location = var.location
}

# Shared VNet and subnet for all VMs
resource "azurerm_virtual_network" "main" {
  name                = "vnet-vms-demo"
  location            = var.location
  resource_group_name = azurerm_resource_group.vms.name
  address_space       = ["10.0.0.0/24"]
}

resource "azurerm_subnet" "main" {
  name                 = "subnet-vms"
  resource_group_name  = azurerm_resource_group.vms.name
  virtual_network_name = azurerm_virtual_network.main.name
  address_prefixes     = ["10.0.0.0/24"]
}

# ── One NIC and VM per entry in var.virtual_machines ──────────────────────────
#
# Using for_each over a map means:
#   - Adding a new VM = terraform creates only that VM
#   - Removing one VM = terraform destroys only that VM
#   - Renaming a key = state mv (destroy + create) — plan carefully
#
# With count: removing index 1 from a 3-element list would destroy VMs at
# indices 1 and 2, then recreate VM 2 at index 1 — very destructive.

resource "azurerm_network_interface" "vm" {
  for_each = var.virtual_machines

  name                = "nic-${each.key}"
  location            = var.location
  resource_group_name = azurerm_resource_group.vms.name

  ip_configuration {
    name                          = "internal"
    subnet_id                     = azurerm_subnet.main.id
    private_ip_address_allocation = "Dynamic"
  }
}

resource "azurerm_linux_virtual_machine" "vm" {
  for_each = var.virtual_machines

  name                = "vm-${each.key}"
  location            = var.location
  resource_group_name = azurerm_resource_group.vms.name

  size                = each.value.size
  admin_username      = "azureuser"
  network_interface_ids = [azurerm_network_interface.vm[each.key].id]

  # Use SSH key auth — never passwords
  admin_ssh_key {
    username   = "azureuser"
    public_key = each.value.ssh_public_key != "" ? each.value.ssh_public_key : var.default_ssh_public_key
  }

  os_disk {
    caching              = "ReadWrite"
    storage_account_type = each.value.os_disk_type
  }

  source_image_reference {
    publisher = "Canonical"
    offer     = "0001-com-ubuntu-server-jammy"
    sku       = "22_04-lts-gen2"
    version   = "latest"
  }

  tags = merge(
    { managed_by = "terraform" },
    each.value.tags
  )
}
