resource "azurerm_service_plan" "this" {
  name                       = local.name
  resource_group_name        = var.resource_group_name
  location                   = var.location
  os_type                    = var.os_type
  sku_name                   = var.sku_name
  app_service_environment_id = var.app_service_environment_id

  worker_count                    = var.worker_count
  per_site_scaling_enabled        = var.per_site_scaling_enabled
  premium_plan_auto_scale_enabled = var.premium_plan_auto_scale_enabled
  maximum_elastic_worker_count    = var.maximum_elastic_worker_count
  zone_balancing_enabled          = var.zone_balancing_enabled
  tags                            = local.tags
}
