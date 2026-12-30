provider "azurerm" {
  features {}
}

module "plan" {
  source              = "../.."
  workload            = "orders"
  environment         = "dev"
  resource_group_name = "rg-orders-dev"
  location            = "eastus"
  sku_name            = "B1"
}

output "service_plan_id" {
  value = module.plan.id
}
