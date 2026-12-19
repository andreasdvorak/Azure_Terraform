resource "azurerm_resource_group" "monitoring" {
  name     = "rg-monitoring"
  location = "West Europe"

  tags = {
    environment    = var.environment_name
    responsibility = var.responsibility
  }
}

# Action Group für Benachrichtigungen
resource "azurerm_monitor_action_group" "alerts" {
  name                = "vm-alerts-action-group"
  resource_group_name = azurerm_resource_group.monitoring.name
  short_name          = "vmalerts"

  email_receiver {
    name          = "admin-email"
    email_address = "admin@example.com"
  }
}

data "azurerm_resources" "vms" {
  type = "Microsoft.Compute/virtualMachines"
  required_tags = {
    environment = "prod"
  }
}

# Metric Alert für CPU-Auslastung
resource "azurerm_monitor_metric_alert" "cpu_alert" {
  name                = "vm-cpu-alert"
  resource_group_name = azurerm_resource_group.monitoring.name
  scopes              = [for vm in data.azurerm_resources.vms.resources : vm.id]
  description         = "Alert when CPU > 80%"
  severity            = 2
  frequency           = "PT5M" # alle 5 Minuten prüfen
  window_size         = "PT5M"
  enabled             = true

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "Percentage CPU"
    aggregation      = "Average"
    operator         = "GreaterThan"
    threshold        = 80
  }

  action {
    action_group_id = azurerm_monitor_action_group.alerts.id
  }
}

# Available Memory 
resource "azurerm_monitor_metric_alert" "memory_alert" {
  name                = "vm-memory-alert"
  resource_group_name = azurerm_resource_group.monitoring.name
  scopes              = [for vm in data.azurerm_resources.vms.resources : vm.id]
  description         = "Alert when Available Memory < 500 MB"
  severity            = 2
  frequency           = "PT5M"
  window_size         = "PT5M"
  enabled             = true

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "Available Memory Bytes"
    aggregation      = "Average"
    operator         = "LessThan"
    threshold        = 524288000 # 500 MB in Bytes
  }

  action {
    action_group_id = azurerm_monitor_action_group.alerts.id
  }
}


# VM Availability Alert
resource "azurerm_monitor_metric_alert" "availability_alert" {
  name                = "vm-availability-alert"
  resource_group_name = azurerm_resource_group.monitoring.name
  scopes              = [for vm in data.azurerm_resources.vms.resources : vm.id]
  description         = "Alert when VM Availability < 99%"
  severity            = 1
  frequency           = "PT5M"
  window_size         = "PT5M"
  enabled             = true

  criteria {
    metric_namespace = "Microsoft.Compute/virtualMachines"
    metric_name      = "VmAvailabilityMetric"
    aggregation      = "Average"
    operator         = "LessThan"
    threshold        = 99
  }

  action {
    action_group_id = azurerm_monitor_action_group.alerts.id
  }
}
