data "azurerm_storage_account" "backend" {
  name                = var.backend_storage_account
  resource_group_name = var.backend_resource_group
}

resource "azurerm_resource_group" "main" {
  name     = "rg-storage-monitor"
  location = var.location

  tags = {
    environment    = var.environment_name
    responsibility = var.responsibility
  }
}

# Blob service logs are configured on the Blob service resource, not the account.
resource "azurerm_monitor_diagnostic_setting" "storage_logs" {
  name                       = "storage-blob-diag"
  target_resource_id         = "${data.azurerm_storage_account.backend.id}/blobServices/default"
  log_analytics_workspace_id = var.log_analytics_workspace_id

  enabled_log {
    category = "StorageRead"
  }

  enabled_log {
    category = "StorageWrite"
  }

  enabled_log {
    category = "StorageDelete"
  }
}

resource "azurerm_monitor_diagnostic_setting" "storage_metrics" {
  name                       = "storage-metrics"
  target_resource_id         = data.azurerm_storage_account.backend.id
  log_analytics_workspace_id = var.log_analytics_workspace_id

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
  scopes              = [data.azurerm_storage_account.backend.id]
  description         = "Alert when storage account exceeds capacity threshold"
  severity            = 2
  window_size         = "PT1H"
  frequency           = "PT1H"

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