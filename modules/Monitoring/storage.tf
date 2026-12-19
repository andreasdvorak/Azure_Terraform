resource "azurerm_resource_group" "main" {
  name     = "rg-storage-monitor"
  location = "West Europe"

  tags = {
    environment = var.environment_name
    responsibility = var.responsibility
  }
}

# Diagnoseeinstellungen für Storage Account
resource "azurerm_monitor_diagnostic_setting" "storage_diag" {
  name               = "storage-diag"
  target_resource_id = var.backend_storage_account

  log_analytics_workspace_id = var.log_analytics_workspace_id

  # Logs aktivieren
  enabled_log {
    category = "StorageRead"
  }

  enabled_log {
    category = "StorageWrite"
  }

  enabled_log {
    category = "StorageDelete"
  }

  # Metriken aktivieren
  enabled_metric {
    category = "Capacity"
  }

  enabled_metric {
    category = "Transaction"
  }
}

# Action Group für Alerts
resource "azurerm_monitor_action_group" "main" {
  name                = "storage-alert-action"
  resource_group_name = azurerm_resource_group.main.name
  short_name          = "storalert"

  email_receiver {
    name          = "admin-email"
    email_address = "admin@example.com"
  }
}

# Metric Alert für UsedCapacity
resource "azurerm_monitor_metric_alert" "storage_capacity_alert" {
  name                = "storage-capacity-alert"
  resource_group_name = azurerm_resource_group.main.name
  scopes              = [var.backend_storage_account]
  description         = "Alert when storage account exceeds capacity threshold"
  severity            = 2
  window_size         = "PT5M"
  frequency           = "PT1M"

  criteria {
    metric_namespace = "Microsoft.Storage/storageAccounts"
    metric_name      = "UsedCapacity"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 500000000000 # 500 GB in Bytes
  }

  action {
    action_group_id = azurerm_monitor_action_group.main.id
  }
}