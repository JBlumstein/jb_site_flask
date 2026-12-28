terraform {
  required_version = "1.17.3"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "5.12.0"
    }
  }
}

provider "azurerm" {
  features {}
  subscription_id = "a4bc2b71-b16c-4c05-a1b4-75480987dd42"
}