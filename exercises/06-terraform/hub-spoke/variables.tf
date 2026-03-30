variable "location" {
  type        = string
  default     = "eastus"
  description = "Azure region for all resources"
}

variable "environment" {
  type        = string
  default     = "dev"
  description = "Environment name (dev, staging, prod)"
  validation {
    condition     = contains(["dev", "staging", "prod"], var.environment)
    error_message = "environment must be one of: dev, staging, prod."
  }
}

variable "spokes" {
  type = map(object({
    address_space = string
  }))
  default = {
    app = {
      address_space = "10.1.0.0/16"
    }
    data = {
      address_space = "10.2.0.0/16"
    }
  }
  description = "Map of spoke VNets to create. Key = workload name, value = config."
}
