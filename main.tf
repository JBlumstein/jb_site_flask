resource "azurerm_resource_group" "site" {
  name     = "rg-website-dev"
  location = "eastus"
  tags = {
    environment = "dev"
    managed_by  = "terraform"
  }
}