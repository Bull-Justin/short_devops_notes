variable "name" {
  type        = string
  description = "Name of the spoke VNet"
}

variable "location" {
  type        = string
  description = "Azure region"
}

variable "resource_group_name" {
  type        = string
  description = "Resource group for the spoke VNet"
}

variable "address_space" {
  type        = string
  description = "CIDR block for the spoke VNet (e.g. 10.1.0.0/16)"
  validation {
    condition     = can(cidrnetmask(var.address_space))
    error_message = "address_space must be a valid CIDR block."
  }
}

variable "hub_vnet_id" {
  type        = string
  description = "Resource ID of the hub VNet to peer with"
}

variable "hub_vnet_name" {
  type        = string
  description = "Name of the hub VNet (needed to create the return peering)"
}

variable "hub_resource_group_name" {
  type        = string
  description = "Resource group of the hub VNet"
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags to apply to all resources"
}
