variables {
  workload            = "Orders"
  environment         = "dev"
  location            = "eastus"
  resource_group_name = "rg-orders-dev"
  sku_name            = "B1"
}
run "defaults" {
  command = plan
  assert {
    condition     = local.name == "asp-orders-dev" && local.tags.ManagedBy == "Terraform" && var.os_type == "Linux"
    error_message = "Check CAF name, tags and default OS."
  }
}
run "custom_name" {
  command = plan
  variables {
    name_override       = "ASP-orders-test"
    enable_default_tags = false
    tags                = { Owner = "team" }
  }
  assert {
    condition     = local.name == "asp-orders-test" && length(local.tags) == 1 && local.tags.Owner == "team"
    error_message = "Explicit names and caller tags must be preserved."
  }
}
run "bad_prefix" {
  command = plan
  variables { name_override = "app-orders" }
  expect_failures = [var.name_override]
}
run "invalid_capacity" {
  command = plan
  variables { worker_count = 1.5 }
  expect_failures = [var.worker_count]
}
run "isolated_requires_environment" {
  command = plan
  variables { sku_name = "I1v2" }
  expect_failures = [var.app_service_environment_id]
}
run "premium_only" {
  command = plan
  variables { premium_plan_auto_scale_enabled = true }
  expect_failures = [var.premium_plan_auto_scale_enabled]
}
run "invalid_elastic_limit" {
  command = plan
  variables {
    sku_name                     = "EP1"
    worker_count                 = 3
    maximum_elastic_worker_count = 2
  }
  expect_failures = [var.maximum_elastic_worker_count]
}
run "unsupported_zones" {
  command = plan
  variables { zone_balancing_enabled = true }
  expect_failures = [var.zone_balancing_enabled]
}
run "invalid_os" {
  command = plan
  variables { os_type = "Node" }
  expect_failures = [var.os_type]
}

run "autoscale_conflict" {
  command = plan
  variables {
    sku_name                        = "P1v3"
    premium_plan_auto_scale_enabled = true
    autoscale                       = { minimum = 1, maximum = 5, default = 2 }
  }
  expect_failures = [var.autoscale]
}

run "autoscale_fixed" {
  command = plan
  variables {
    sku_name     = "P1v3"
    worker_count = 2
    autoscale    = { minimum = 1, maximum = 5, default = 2 }
  }
  expect_failures = [var.autoscale]
}

run "autoscale_thresholds" {
  command = plan
  variables {
    sku_name = "P1v3"

    autoscale = { minimum = 1, maximum = 5, default = 2, cpu_scale_in_threshold = 75 }
  }
  expect_failures = [var.autoscale]
}

run "autoscale_basic" {
  command = plan
  variables {
    sku_name = "B1"

    autoscale = { minimum = 1, maximum = 5, default = 2 }
  }
  expect_failures = [var.autoscale]
}
