variable "name" {
  type        = string
  description = "Name of the hub VNet"
}

variable "location" {
  type        = string
  description = "Azure region"
}

variable "resource_group_name" {
  type        = string
  description = "Resource group to deploy into"
}

variable "address_space" {
  type        = string
  description = "CIDR block for the hub VNet (e.g. 10.0.0.0/16)"
  validation {
    condition     = can(cidrnetmask(var.address_space))
    error_message = "address_space must be a valid CIDR block."
  }
}

variable "tags" {
  type        = map(string)
  default     = {}
  description = "Tags to apply to all resources"
}
