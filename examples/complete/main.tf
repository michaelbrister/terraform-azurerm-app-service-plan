provider "azurerm" {
  features {}
}

module "plan" {
  source                 = "../.."
  workload               = "orders"
  environment            = "prod"
  location_short         = "eus"
  instance               = "01"
  resource_group_name    = "rg-orders-prod"
  location               = "eastus"
  os_type                = "Windows"
  sku_name               = "P1v3"
  worker_count           = 3
  zone_balancing_enabled = true
  tags                   = { Owner = "platform" }

  monitoring = {
    action_group_ids = [var.action_group_id]
    diagnostics      = { workspace_id = var.workspace_id }
    alerts = {
      plan-cpu = {
        metric_name = "CpuPercentage"
        threshold   = 80
      }
      plan-memory = {
        metric_name = "MemoryPercentage"
        threshold   = 85
      }
    }
    activity_alerts = {
      plan-delete = {
        operation_name = "Microsoft.Web/serverfarms/delete"
        status         = "Succeeded"
      }
    }
  }
}
