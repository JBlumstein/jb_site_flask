output "app_url" {
  value = "https://${azurerm_container_app.sitecontainerapp.ingress[0].fqdn}"
}

output "login_server" {
  value = azurerm_container_registry.acr.login_server
}