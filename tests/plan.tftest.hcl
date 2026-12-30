mock_provider "azurerm" {}
variables {
  workload            = "Orders"
  environment         = "dev"
  location_short      = "eus"
  instance            = "01"
  resource_group_name = "rg-orders-dev"
  location            = "eastus"
  sku_name            = "B1"
}
run "linux_defaults" {
  command = plan
  assert {
    condition     = output.autoscale_setting_id == null && output.name == "asp-orders-dev-eus-01" && output.os_type == "Linux" && output.sku_name == "B1" && !azurerm_service_plan.this.premium_plan_auto_scale_enabled && length(output.monitor_metric_alert_ids) == 0 && output.diagnostic_setting_id == null
    error_message = "Unexpected default plan or monitoring."
  }
}
run "windows_premium" {
  command = plan
  variables {
    os_type                = "Windows"
    sku_name               = "P1v3"
    worker_count           = 3
    zone_balancing_enabled = true
    tags                   = { ManagedBy = "platform" }
    monitoring = {
      alerts          = { plan-cpu = { metric_name = "CpuPercentage", threshold = 80 } }
      diagnostics     = { workspace_id = "/subscriptions/11111111-1111-4111-8111-111111111111/resourceGroups/rg-orders/providers/Microsoft.OperationalInsights/workspaces/law-orders" }
      activity_alerts = { plan-delete = { operation_name = "Microsoft.Web/serverfarms/delete" } }
    }
  }
  assert {
    condition     = output.worker_count == 3 && output.os_type == "Windows" && azurerm_service_plan.this.zone_balancing_enabled && azurerm_service_plan.this.tags.ManagedBy == "platform" && length(module.diagnostics) == 1 && contains(keys(output.monitor_metric_alert_ids), "plan-cpu") && length(output.activity_alert_ids) == 1
    error_message = "Windows settings or monitoring wiring changed."
  }
}
run "windows_container" {
  command = plan
  variables {
    sku_name = "P1v3"
    os_type  = "WindowsContainer"
  }
  assert {
    condition     = output.os_type == "WindowsContainer"
    error_message = "Windows container plan must retain its OS type."
  }
}
run "automatic_scaling" {
  command = plan
  variables {
    sku_name                        = "P1v3"
    premium_plan_auto_scale_enabled = true
    maximum_elastic_worker_count    = 6
  }
  assert {
    condition     = azurerm_service_plan.this.maximum_elastic_worker_count == 6 && azurerm_service_plan.this.premium_plan_auto_scale_enabled
    error_message = "Expected premium scaling configuration."
  }
}

run "monitor_scaling" {
  command = plan
  variables {
    sku_name  = "S1"
    autoscale = { minimum = 1, maximum = 5, default = 2 }
  }
  assert {
    condition     = length(module.autoscale) == 1 && module.autoscale[0].name == "asp-orders-dev-eus-01-autoscale"
    error_message = "Expected one autoscale setting."
  }
}
