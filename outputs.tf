output "id" {
  description = "Plan resource ID for the consuming app service_plan_id."
  value       = azurerm_service_plan.this.id
}

output "name" {
  description = "Resolved App Service Plan name."
  value       = azurerm_service_plan.this.name
}

output "resource_group_name" {
  description = "Resource group containing the plan."
  value       = azurerm_service_plan.this.resource_group_name
}

output "location" {
  description = "Region hosting the plan."
  value       = azurerm_service_plan.this.location
}

output "os_type" {
  description = "Hosting operating system."
  value       = azurerm_service_plan.this.os_type
}

output "sku_name" {
  description = "Plan SKU."
  value       = azurerm_service_plan.this.sku_name
}

output "worker_count" {
  description = "Number of allocated workers."
  value       = azurerm_service_plan.this.worker_count
}

output "kind" {
  description = "Plan kind reported by Azure."
  value       = azurerm_service_plan.this.kind
}

output "reserved" {
  description = "Whether Azure marks the plan as reserved."
  value       = azurerm_service_plan.this.reserved
}

output "monitor_metric_alert_ids" {
  description = "Monitor metric alert ids."
  value       = { for name, rule in module.monitor_metric_alert : name => rule.id }
}

output "diagnostic_setting_id" {
  description = "Diagnostic setting id."
  value       = one(module.diagnostics[*].id)
}

output "activity_alert_ids" {
  description = "Activity alert ids."
  value       = { for key, rule in module.activity_alert : key => rule.id }
}

output "autoscale_setting_id" {
  description = "Azure Monitor autoscale setting ID when enabled."
  value       = one(module.autoscale[*].id)
}
