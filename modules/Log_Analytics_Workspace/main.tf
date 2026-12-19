resource "azurerm_resource_group" "main" {
  location = var.location
  name     = "rg-monitoring-${var.environment_name}"

  tags = {
    environment    = var.environment_name
    responsibility = var.responsibility
  }
}

resource "azurerm_log_analytics_workspace" "main" {
  name                = "log-monitoring-${var.environment_name}"
  location            = var.location
  resource_group_name = azurerm_resource_group.main.name
  sku                 = "PerGB2018"
  retention_in_days   = 30
}
