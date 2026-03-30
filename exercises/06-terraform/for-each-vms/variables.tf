variable "location" {
  type    = string
  default = "eastus"
}

variable "default_ssh_public_key" {
  type        = string
  description = "Default SSH public key for all VMs (can be overridden per VM)"
  sensitive   = true
}

variable "virtual_machines" {
  type = map(object({
    size            = string
    os_disk_type    = string
    ssh_public_key  = string   # leave empty "" to use default_ssh_public_key
    tags            = map(string)
  }))
  description = "Map of VMs to create. Key becomes part of the VM name."

  default = {
    web-01 = {
      size           = "Standard_B2s"
      os_disk_type   = "Standard_LRS"
      ssh_public_key = ""
      tags           = { role = "web" }
    }
    web-02 = {
      size           = "Standard_B2s"
      os_disk_type   = "Standard_LRS"
      ssh_public_key = ""
      tags           = { role = "web" }
    }
    worker-01 = {
      size           = "Standard_B4ms"
      os_disk_type   = "Premium_LRS"
      ssh_public_key = ""
      tags           = { role = "worker" }
    }
  }
}
