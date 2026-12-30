locals {
  caf_prefix     = "asp"
  generated_name = lower(join("-", compact([local.caf_prefix, var.workload, var.environment, var.location_short, var.instance])))
  name           = var.name_override == null ? local.generated_name : lower(var.name_override)
  is_isolated    = startswith(var.sku_name, "I")
  default_tags = var.enable_default_tags ? {
    Environment = var.environment
    Workload    = var.workload
    ManagedBy   = "Terraform"
  } : {}
  tags = merge(local.default_tags, var.tags)
}
