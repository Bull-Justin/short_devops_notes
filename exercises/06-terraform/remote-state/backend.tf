# Remote state on Azure Blob Storage with automatic state locking via blob leases.
#
# BEFORE running terraform init, create the storage account:
#
#   az group create -n rg-tfstate -l eastus
#   az storage account create -n tfstate$RANDOM -g rg-tfstate --sku Standard_LRS \
#     --min-tls-version TLS1_2 --allow-blob-public-access false
#   az storage container create -n tfstate --account-name <storage_account_name>
#
# Then replace the values below and run: terraform init

terraform {
  backend "azurerm" {
    resource_group_name  = "rg-tfstate"
    storage_account_name = "tfstate12345"        # replace with your storage account name
    container_name       = "tfstate"
    key                  = "hub-spoke/dev.tfstate"

    # Authentication options (pick one):
    # 1. Azure CLI (local dev): no extra config needed if logged in with az login
    # 2. Managed Identity (CI/CD): use_oidc = true
    # 3. Service Principal: set ARM_* environment variables
    use_oidc = false
  }
}
