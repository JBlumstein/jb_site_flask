resource "azurerm_resource_group" "site" {
  name     = "rg-website-dev"
  location = "eastus"
  tags = {
    environment = "dev"
    managed_by  = "terraform"
  }
}

resource "azurerm_role_assignment" "gh_blob_contributor" {
  scope                = azurerm_resource_group.site.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = "08c4a69d-d78c-4a6b-9e94-a36d6002cdb2"
}

resource "azurerm_storage_account" "stjonahsitedev" {
  name                     = "stjonahsitedev"
  resource_group_name      = azurerm_resource_group.site.name
  location                 = azurerm_resource_group.site.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"
  min_tls_version          = "TLS1_2"

  allow_nested_items_to_be_public = false

  tags = {
    environment = azurerm_resource_group.site.tags.environment
    managed_by  = azurerm_resource_group.site.tags.managed_by
  }
}

resource "azurerm_storage_account_static_website" "site" {
  storage_account_id = azurerm_storage_account.stjonahsitedev.id
  index_document     = "index.html"
  error_404_document = "404.html"
}