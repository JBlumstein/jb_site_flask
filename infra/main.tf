resource "azurerm_resource_group" "site" {
  name     = "rg-website-dev"
  location = "eastus"
  tags = {
    environment = "dev"
    managed_by  = "terraform"
  }
}

resource "azurerm_cosmosdb_account" "cosmosdbaccount" {
  name                = "cosmos-jonah-site-dev"
  resource_group_name = azurerm_resource_group.site.name
  location            = azurerm_resource_group.site.location
  free_tier_enabled   = true
  offer_type          = "Standard"

  geo_location {
    location          = "eastus"
    failover_priority = 0
  }

  consistency_policy {
    consistency_level = "Session"
  }
}

resource "azurerm_cosmosdb_sql_database" "cosmosdbsqldb" {
  name                = "site-db"
  resource_group_name = azurerm_cosmosdb_account.cosmosdbaccount.resource_group_name
  account_name        = azurerm_cosmosdb_account.cosmosdbaccount.name
  throughput          = 400
}

resource "azurerm_cosmosdb_sql_container" "cosmosdbsqlcontainer" {
  name                  = "page-events"
  resource_group_name   = azurerm_cosmosdb_account.cosmosdbaccount.resource_group_name
  account_name          = azurerm_cosmosdb_account.cosmosdbaccount.name
  database_name         = azurerm_cosmosdb_sql_database.cosmosdbsqldb.name
  partition_key_paths   = ["/page"]
  partition_key_version = 2
  default_ttl           = 31536000
}

resource "azurerm_cosmosdb_sql_role_assignment" "cosmosdbsqlroleassignment" {
  resource_group_name = azurerm_resource_group.site.name
  account_name        = azurerm_cosmosdb_account.cosmosdbaccount.name
  role_definition_id  = "${azurerm_cosmosdb_account.cosmosdbaccount.id}/sqlRoleDefinitions/00000000-0000-0000-0000-000000000002"
  principal_id        = azurerm_user_assigned_identity.userassignedidentity.principal_id
  scope               = azurerm_cosmosdb_account.cosmosdbaccount.id
}

resource "azurerm_log_analytics_workspace" "sitelogs" {
  name                = "site-logs"
  location            = azurerm_resource_group.site.location
  resource_group_name = azurerm_resource_group.site.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
}

resource "azurerm_container_app_environment" "sitecontainerappenv" {
  name                       = "site-container-app-env"
  location                   = azurerm_resource_group.site.location
  resource_group_name        = azurerm_resource_group.site.name
  logs_destination           = "log-analytics"
  log_analytics_workspace_id = azurerm_log_analytics_workspace.sitelogs.id

  workload_profile {
    name                  = "Consumption"
    workload_profile_type = "Consumption"
  }
}

resource "azurerm_container_app" "sitecontainerapp" {
  name                         = "site-container-app"
  container_app_environment_id = azurerm_container_app_environment.sitecontainerappenv.id
  resource_group_name          = azurerm_resource_group.site.name
  revision_mode                = "Single"
  workload_profile_name        = "Consumption"

  template {
    container {
      name   = "sitecontainerapp"
      image  = "mcr.microsoft.com/k8se/quickstart:latest"
      cpu    = 0.25
      memory = "0.5Gi"
    }
    min_replicas = 1
    max_replicas = 1
  }

  identity {
    type         = "UserAssigned"
    identity_ids = [azurerm_user_assigned_identity.userassignedidentity.id]
  }

  registry {
    server   = azurerm_container_registry.acr.login_server
    identity = azurerm_user_assigned_identity.userassignedidentity.id
  }

  ingress {
    external_enabled = true
    target_port      = 8000
    traffic_weight {
      latest_revision = true
      percentage      = 100
    }
  }

  lifecycle {
    ignore_changes = [template[0].container[0].image]
  }
}

resource "azurerm_container_registry" "acr" {
  name                = "crjonahsitedev"
  resource_group_name = azurerm_resource_group.site.name
  location            = azurerm_resource_group.site.location
  sku                 = "Basic"
  admin_enabled       = false
}

resource "azurerm_user_assigned_identity" "userassignedidentity" {
  location            = azurerm_resource_group.site.location
  name                = "userassignedidentity"
  resource_group_name = azurerm_resource_group.site.name
}

resource "azurerm_container_app_custom_domain" "www" {
  name             = "www.blumste.in"
  container_app_id = azurerm_container_app.sitecontainerapp.id

  lifecycle {
    ignore_changes = [
      certificate_binding_type,
      container_app_environment_certificate_id,
    ]
  }
}

resource "azurerm_container_app_environment_managed_certificate" "www" {
  name                         = "cert-www-blumste-in"
  container_app_environment_id = azurerm_container_app_environment.sitecontainerappenv.id
  subject_name                 = "www.blumste.in"
  domain_control_validation    = "CNAME"

  depends_on = [azurerm_container_app_custom_domain.www]
}

resource "azurerm_container_app_custom_domain" "root" {
  name             = "blumste.in"
  container_app_id = azurerm_container_app.sitecontainerapp.id

  lifecycle {
    ignore_changes = [
      certificate_binding_type,
      container_app_environment_certificate_id,
    ]
  }
}

resource "azurerm_container_app_environment_managed_certificate" "root" {
  name                         = "cert-blumste-in"
  container_app_environment_id = azurerm_container_app_environment.sitecontainerappenv.id
  subject_name                 = "blumste.in"
  domain_control_validation    = "HTTP"

  depends_on = [azurerm_container_app_custom_domain.root]
}