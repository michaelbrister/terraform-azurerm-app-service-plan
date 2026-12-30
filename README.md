# Azure App Service Plan

Creates an Azure App Service Plan in an existing resource group. Configure runtimes and images on each consuming app. Multiple compatible apps can reference the same plan ID.

## Usage

```hcl
module "plan" {
  source              = "../../terraform-azurerm-app-service-plan"
  workload            = "orders"
  environment         = "prod"
  location_short      = "eus"
  instance            = "01"
  resource_group_name = "rg-orders-prod"
  location            = "eastus"
  os_type             = "Linux"
  sku_name            = "P1v3"
  worker_count        = 3
}
```

This generates `asp-orders-prod-eus-01`. The lowercase naming pattern is `asp-<workload>-<environment>[-<location_short>][-<instance>]`. Overrides must retain the prefix and fit within 60 characters. Caller tags override Environment, Workload and ManagedBy. Disable the defaults with `enable_default_tags = false`.

Use [basic](examples/basic) for a Linux plan or [complete](examples/complete) for a Windows plan with zone balancing, metric alerts, diagnostic export and a deletion alert.

## Capacity and hosting

- Supply an explicit `sku_name` and choose `Linux` (default), `Windows` or `WindowsContainer` for `os_type`. Confirm SKU and zone availability in the target region. Changing the OS replaces the plan.
- Omit `worker_count` to accept the platform default. Use `per_site_scaling_enabled` or `zone_balancing_enabled` on supported tiers. Both default to false.
- Set `premium_plan_auto_scale_enabled` for supported Premium plans. Use `maximum_elastic_worker_count` to cap eligible scale-out.
- Isolated plans require an existing `app_service_environment_id`. An app's inbound private endpoint belongs to the web app.
- Pass `module.plan.id` and `module.plan.os_type` to the [web app module](https://github.com/michaelbrister/terraform-azurerm-app-service). Apps in one plan share compute. Use separate plans for independent capacity or isolation.

Outputs include `id`, `name`, `resource_group_name`, `location`, `os_type`, `sku_name`, `worker_count`, `kind` and `reserved`.

## Optional monitoring

Set `monitoring.alerts` to named static or dynamic rules for `Microsoft.Web/serverfarms`. Supply an existing workspace ID in `monitoring.diagnostics.workspace_id` to export AllMetrics. Use `monitoring.activity_alerts` for administrative events. The shared `monitoring.action_group_ids` list can be overridden per rule. Outputs are `monitor_metric_alert_ids`, `activity_alert_ids` and `diagnostic_setting_id`. Omitting monitoring creates no monitoring resources. Use distinct rule keys across apps and plans sharing a naming pattern.

See [App Service Plan hosting](https://learn.microsoft.com/en-us/azure/app-service/overview-hosting-plans), [plan metrics](https://learn.microsoft.com/en-us/azure/azure-monitor/reference/supported-metrics/microsoft-web-serverfarms-metrics) and [AzureRM service plan options](https://registry.terraform.io/providers/hashicorp/azurerm/4.81.0/docs/resources/service_plan).

## CPU autoscaling

For an eligible Standard, Premium or Isolated plan, omit `worker_count`, leave `premium_plan_auto_scale_enabled` false and add this input to your plan call.

```hcl
autoscale = {
  minimum                 = 2
  maximum                 = 10
  default                 = 2
  cpu_scale_out_threshold = 75
  cpu_scale_in_threshold  = 30
}
```

The thresholds shown are optional defaults. Five-minute average CPU above 75% adds one worker with a five-minute cooldown. Below 30% it removes one with a fifteen-minute cooldown. Choose limits supported by your SKU. Zone balancing requires a minimum of two. The default count is a fallback. Omitting autoscale leaves the policy disabled and `autoscale_setting_id` null.

## Dependencies and tests

Use Terraform 1.9+, AzureRM ~> 4.81 and Go 1.26+ for Terratest. The caller configures AzureRM. Terraform downloads the following dependencies from GitHub at v0.1.0 during initialization, including when optional features are disabled.

- `terraform-azurerm-monitor-autoscale-setting`
- `terraform-azurerm-monitor-metric-alert`
- `terraform-azurerm-monitor-activity-log-alert`
- `terraform-azurerm-monitor-diagnostic-setting`

Run from the module directory. Tests use isolated fixtures, mocked AzureRM plans and example validation. Offline mode only checks inputs and naming. Neither mode provisions resources.

```sh
terraform fmt -check -recursive
(cd test && go test -count=1 ./...)
(cd test && TERRATEST_OFFLINE=true go test -count=1 ./...)
```

## Module checks

Run `make docs` after changing the interface. Run `make check` for formatting, validation, TFLint, mocked tests, documentation drift and a Trivy configuration scan. Run `make test-integration` for the provider-backed mock suite. See the CI workflow for tool versions.

<!-- BEGIN_TF_DOCS -->
## Requirements

| Name | Version |
| ---- | ------- |
| <a name="requirement_terraform"></a> [terraform](#requirement\_terraform) | >= 1.9.0 |
| <a name="requirement_azurerm"></a> [azurerm](#requirement\_azurerm) | ~> 4.81 |

## Providers

| Name | Version |
| ---- | ------- |
| <a name="provider_azurerm"></a> [azurerm](#provider\_azurerm) | ~> 4.81 |

## Modules

| Name | Source | Version |
| ---- | ------ | ------- |
| <a name="module_activity_alert"></a> [activity\_alert](#module\_activity\_alert) | git::https://github.com/michaelbrister/terraform-azurerm-monitor-activity-log-alert.git | v0.1.0 |
| <a name="module_autoscale"></a> [autoscale](#module\_autoscale) | git::https://github.com/michaelbrister/terraform-azurerm-monitor-autoscale-setting.git | v0.1.0 |
| <a name="module_diagnostics"></a> [diagnostics](#module\_diagnostics) | git::https://github.com/michaelbrister/terraform-azurerm-monitor-diagnostic-setting.git | v0.1.0 |
| <a name="module_monitor_metric_alert"></a> [monitor\_metric\_alert](#module\_monitor\_metric\_alert) | git::https://github.com/michaelbrister/terraform-azurerm-monitor-metric-alert.git | v0.1.0 |

## Resources

| Name | Type |
| ---- | ---- |
| [azurerm_service_plan.this](https://registry.terraform.io/providers/hashicorp/azurerm/latest/docs/resources/service_plan) | resource |

## Inputs

| Name | Description | Type | Default | Required |
| ---- | ----------- | ---- | ------- | :------: |
| <a name="input_app_service_environment_id"></a> [app\_service\_environment\_id](#input\_app\_service\_environment\_id) | Existing App Service Environment resource ID for an Isolated plan. | `string` | `null` | no |
| <a name="input_autoscale"></a> [autoscale](#input\_autoscale) | Optional Azure Monitor CPU scaling. Leave worker\_count unset so Azure controls capacity. | <pre>object({<br/>    minimum                 = number<br/>    maximum                 = number<br/>    default                 = number<br/>    cpu_scale_out_threshold = optional(number, 75)<br/>    cpu_scale_in_threshold  = optional(number, 30)<br/>  })</pre> | `null` | no |
| <a name="input_enable_default_tags"></a> [enable\_default\_tags](#input\_enable\_default\_tags) | When true, merges default CAF-aligned tags (Environment, Workload, ManagedBy) with var.tags. | `bool` | `true` | no |
| <a name="input_environment"></a> [environment](#input\_environment) | Environment identifier used in CAF naming and default tags (e.g., dev, test, stg, prod). | `string` | n/a | yes |
| <a name="input_instance"></a> [instance](#input\_instance) | Optional instance suffix for CAF naming when deploying multiple instances (e.g., 001, 01). | `string` | `null` | no |
| <a name="input_location"></a> [location](#input\_location) | Azure region for the plan. | `string` | n/a | yes |
| <a name="input_location_short"></a> [location\_short](#input\_location\_short) | Optional short Azure region code for CAF naming (e.g., eus, eus2, wus2, weu, neu, uks, cac). Omit to keep names shorter. | `string` | `null` | no |
| <a name="input_maximum_elastic_worker_count"></a> [maximum\_elastic\_worker\_count](#input\_maximum\_elastic\_worker\_count) | Maximum scale-out capacity for Elastic Premium, Workflow Standard or automatically scaled Premium plans. | `number` | `null` | no |
| <a name="input_monitoring"></a> [monitoring](#input\_monitoring) | Optional metric rules scoped to this resource. Per-rule action groups override the shared list. | <pre>object({<br/>    activity_alerts = optional(map(object({<br/>      enabled          = optional(bool, true)<br/>      operation_name   = string<br/>      status           = optional(string)<br/>      action_group_ids = optional(list(string))<br/>    })), {})<br/>    diagnostics      = optional(object({ workspace_id = string }))<br/>    enabled          = optional(bool, true)<br/>    instance         = optional(string)<br/>    action_group_ids = optional(list(string), [])<br/>    alerts = optional(map(object({<br/>      metric_name    = string<br/>      aggregation    = optional(string, "Average")<br/>      operator       = optional(string, "GreaterThanOrEqual")<br/>      threshold      = optional(number)<br/>      severity_alias = optional(string)<br/>      dynamic_threshold = optional(object({<br/>        alert_sensitivity        = optional(string, "Medium")<br/>        evaluation_total_count   = optional(number, 4)<br/>        evaluation_failure_count = optional(number, 4)<br/>        ignore_data_before       = optional(string)<br/>      }))<br/>      severity           = optional(number, 2)<br/>      enabled            = optional(bool, true)<br/>      description        = optional(string)<br/>      frequency          = optional(string, "PT1M")<br/>      window_size        = optional(string, "PT5M")<br/>      runbook_url        = optional(string)<br/>      webhook_properties = optional(map(string), {})<br/>      dimensions         = optional(map(object({ operator = optional(string, "Include"), values = list(string) })), {})<br/>      action_group_ids   = optional(list(string))<br/>    })), {})<br/>  })</pre> | `{}` | no |
| <a name="input_name_override"></a> [name\_override](#input\_name\_override) | Explicit plan name. Retain the asp- prefix. | `string` | `null` | no |
| <a name="input_os_type"></a> [os\_type](#input\_os\_type) | Hosting operating system. Configure language stacks and container images on the apps. | `string` | `"Linux"` | no |
| <a name="input_per_site_scaling_enabled"></a> [per\_site\_scaling\_enabled](#input\_per\_site\_scaling\_enabled) | Allow individual apps to use a subset of the plan's workers on supported tiers. | `bool` | `false` | no |
| <a name="input_premium_plan_auto_scale_enabled"></a> [premium\_plan\_auto\_scale\_enabled](#input\_premium\_plan\_auto\_scale\_enabled) | Enable App Service automatic scaling for a supported Premium plan. | `bool` | `false` | no |
| <a name="input_resource_group_name"></a> [resource\_group\_name](#input\_resource\_group\_name) | Existing resource group that owns the plan. | `string` | n/a | yes |
| <a name="input_sku_name"></a> [sku\_name](#input\_sku\_name) | AzureRM service plan SKU, for example B1, S1 or P1v3. Set explicitly to choose a pricing tier. | `string` | n/a | yes |
| <a name="input_tags"></a> [tags](#input\_tags) | Map of resource tags to apply to the resources. Overrides default tags on matching keys. | `map(string)` | `{}` | no |
| <a name="input_worker_count"></a> [worker\_count](#input\_worker\_count) | Initial worker capacity. Omit to use the platform default. | `number` | `null` | no |
| <a name="input_workload"></a> [workload](#input\_workload) | Short workload or application name used in CAF naming (asp-<workload>-<environment>[-<location\_short>][-<instance>]). | `string` | n/a | yes |
| <a name="input_zone_balancing_enabled"></a> [zone\_balancing\_enabled](#input\_zone\_balancing\_enabled) | Balance workers across availability zones on a supported SKU in a supported region. | `bool` | `false` | no |

## Outputs

| Name | Description |
| ---- | ----------- |
| <a name="output_activity_alert_ids"></a> [activity\_alert\_ids](#output\_activity\_alert\_ids) | Activity alert ids. |
| <a name="output_autoscale_setting_id"></a> [autoscale\_setting\_id](#output\_autoscale\_setting\_id) | Azure Monitor autoscale setting ID when enabled. |
| <a name="output_diagnostic_setting_id"></a> [diagnostic\_setting\_id](#output\_diagnostic\_setting\_id) | Diagnostic setting id. |
| <a name="output_id"></a> [id](#output\_id) | Plan resource ID for the consuming app service\_plan\_id. |
| <a name="output_kind"></a> [kind](#output\_kind) | Plan kind reported by Azure. |
| <a name="output_location"></a> [location](#output\_location) | Region hosting the plan. |
| <a name="output_monitor_metric_alert_ids"></a> [monitor\_metric\_alert\_ids](#output\_monitor\_metric\_alert\_ids) | Monitor metric alert ids. |
| <a name="output_name"></a> [name](#output\_name) | Resolved App Service Plan name. |
| <a name="output_os_type"></a> [os\_type](#output\_os\_type) | Hosting operating system. |
| <a name="output_reserved"></a> [reserved](#output\_reserved) | Whether Azure marks the plan as reserved. |
| <a name="output_resource_group_name"></a> [resource\_group\_name](#output\_resource\_group\_name) | Resource group containing the plan. |
| <a name="output_sku_name"></a> [sku\_name](#output\_sku\_name) | Plan SKU. |
| <a name="output_worker_count"></a> [worker\_count](#output\_worker\_count) | Number of allocated workers. |
<!-- END_TF_DOCS -->