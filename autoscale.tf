module "autoscale" {
  source = "git::https://github.com/michaelbrister/terraform-azurerm-monitor-autoscale-setting.git?ref=v0.1.0"
  count  = var.autoscale == null ? 0 : 1

  name                = "${local.name}-autoscale"
  resource_group_name = var.resource_group_name
  location            = var.location
  target_resource_id  = azurerm_service_plan.this.id
  tags                = local.tags

  minimum = var.autoscale.minimum
  maximum = var.autoscale.maximum
  default = var.autoscale.default
  rules = {
    cpu_out = {
      metric_name = "CpuPercentage"
      threshold   = var.autoscale.cpu_scale_out_threshold
      direction   = "Increase"
      operator    = "GreaterThan"
    }
    cpu_in = {
      metric_name = "CpuPercentage"
      threshold   = var.autoscale.cpu_scale_in_threshold
      direction   = "Decrease"
      operator    = "LessThan"
      cooldown    = "PT15M"
    }
  }
}
