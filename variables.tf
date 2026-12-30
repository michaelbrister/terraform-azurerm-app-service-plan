variable "workload" {
  description = "Short workload or application name used in CAF naming (asp-<workload>-<environment>[-<location_short>][-<instance>])."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$", lower(var.workload))) && !strcontains(var.workload, "--")
    error_message = "workload must contain only alphanumeric characters and single hyphens, and cannot start or end with a hyphen."
  }
}

variable "environment" {
  description = "Environment identifier used in CAF naming and default tags (e.g., dev, test, stg, prod)."
  type        = string

  validation {
    condition     = can(regex("^[a-z0-9](?:[a-z0-9-]*[a-z0-9])?$", lower(var.environment))) && !strcontains(var.environment, "--")
    error_message = "environment must contain only alphanumeric characters and single hyphens, and cannot start or end with a hyphen."
  }
}

variable "location_short" {
  description = "Optional short Azure region code for CAF naming (e.g., eus, eus2, wus2, weu, neu, uks, cac). Omit to keep names shorter."
  type        = string
  default     = null

  validation {
    condition     = var.location_short == null ? true : can(regex("^[a-z0-9]{2,8}$", lower(var.location_short)))
    error_message = "location_short must be 2 to 8 alphanumeric characters (e.g., eus, eus2, weu)."
  }
}

variable "instance" {
  description = "Optional instance suffix for CAF naming when deploying multiple instances (e.g., 001, 01)."
  type        = string
  default     = null

  validation {
    condition     = var.instance == null ? true : can(regex("^[a-z0-9]{1,6}$", lower(var.instance)))
    error_message = "instance must be 1 to 6 alphanumeric characters (e.g., 001)."
  }
}

variable "name_override" {
  description = "Explicit plan name. Retain the asp- prefix."
  type        = string
  default     = null
  validation {
    condition     = length(var.name_override == null ? local.generated_name : var.name_override) <= 60 && can(regex("^asp-[a-z0-9]+(-[a-z0-9]+)*$", var.name_override == null ? local.generated_name : lower(var.name_override)))
    error_message = "Use an asp- name of at most 60 characters with alphanumeric segments and single hyphens."
  }
}

variable "resource_group_name" {
  description = "Existing resource group that owns the plan."
  type        = string
  nullable    = false
}

variable "location" {
  description = "Azure region for the plan."
  type        = string
  nullable    = false
}

variable "os_type" {
  description = "Hosting operating system. Configure language stacks and container images on the apps."
  type        = string
  default     = "Linux"
  nullable    = false
  validation {
    condition     = contains(["Linux", "Windows", "WindowsContainer"], var.os_type)
    error_message = "Choose Linux, Windows or WindowsContainer."
  }
}

variable "sku_name" {
  description = "AzureRM service plan SKU, for example B1, S1 or P1v3. Set explicitly to choose a pricing tier."
  type        = string
  nullable    = false
  validation {
    condition     = trimspace(var.sku_name) != "" && (var.sku_name != "FC1" || var.os_type == "Linux")
    error_message = "Choose a nonblank SKU. Flex Consumption (FC1) requires Linux."
  }
}

variable "app_service_environment_id" {
  description = "Existing App Service Environment resource ID for an Isolated plan."
  type        = string
  default     = null
  validation {
    condition     = local.is_isolated == (var.app_service_environment_id != null)
    error_message = "Supply an App Service Environment ID exactly when using an Isolated SKU."
  }
}

variable "worker_count" {
  description = "Initial worker capacity. Omit to use the platform default."
  type        = number
  default     = null
  validation {
    condition     = var.worker_count == null ? true : var.worker_count >= 1 && floor(var.worker_count) == var.worker_count
    error_message = "worker_count must be a positive integer."
  }
}

variable "per_site_scaling_enabled" {
  description = "Allow individual apps to use a subset of the plan's workers on supported tiers."
  type        = bool
  default     = false
  nullable    = false
}

variable "premium_plan_auto_scale_enabled" {
  description = "Enable App Service automatic scaling for a supported Premium plan."
  type        = bool
  default     = false
  nullable    = false
  validation {
    condition     = !var.premium_plan_auto_scale_enabled || startswith(var.sku_name, "P")
    error_message = "Automatic scaling requires a Premium plan SKU."
  }
}

variable "maximum_elastic_worker_count" {
  description = "Maximum scale-out capacity for Elastic Premium, Workflow Standard or automatically scaled Premium plans."
  type        = number
  default     = null
  validation {
    condition = var.maximum_elastic_worker_count == null ? true : (
      (startswith(var.sku_name, "EP") || startswith(var.sku_name, "WS") || var.premium_plan_auto_scale_enabled) &&
      floor(var.maximum_elastic_worker_count) == var.maximum_elastic_worker_count &&
      var.maximum_elastic_worker_count >= coalesce(var.worker_count, 1)
    )
    error_message = "Choose a supported elastic or auto-scaled plan and a whole-number maximum at least as large as its worker count."
  }
}

variable "zone_balancing_enabled" {
  description = "Balance workers across availability zones on a supported SKU in a supported region."
  type        = bool
  default     = false
  nullable    = false
  validation {
    condition     = !var.zone_balancing_enabled || (coalesce(var.worker_count, 2) >= 2 && !can(regex("^(B[123]|S[123]|F1|D1|SHARED)$", var.sku_name)))
    error_message = "Zone balancing requires a supported tier and at least two workers when worker_count is specified."
  }
}

variable "enable_default_tags" {
  description = "When true, merges default CAF-aligned tags (Environment, Workload, ManagedBy) with var.tags."
  type        = bool
  default     = true
}

variable "tags" {
  description = "Map of resource tags to apply to the resources. Overrides default tags on matching keys."
  type        = map(string)
  default     = {}
}

variable "monitoring" {
  description = "Optional metric rules scoped to this resource. Per-rule action groups override the shared list."
  type = object({
    activity_alerts = optional(map(object({
      enabled          = optional(bool, true)
      operation_name   = string
      status           = optional(string)
      action_group_ids = optional(list(string))
    })), {})
    diagnostics      = optional(object({ workspace_id = string }))
    enabled          = optional(bool, true)
    instance         = optional(string)
    action_group_ids = optional(list(string), [])
    alerts = optional(map(object({
      metric_name    = string
      aggregation    = optional(string, "Average")
      operator       = optional(string, "GreaterThanOrEqual")
      threshold      = optional(number)
      severity_alias = optional(string)
      dynamic_threshold = optional(object({
        alert_sensitivity        = optional(string, "Medium")
        evaluation_total_count   = optional(number, 4)
        evaluation_failure_count = optional(number, 4)
        ignore_data_before       = optional(string)
      }))
      severity           = optional(number, 2)
      enabled            = optional(bool, true)
      description        = optional(string)
      frequency          = optional(string, "PT1M")
      window_size        = optional(string, "PT5M")
      runbook_url        = optional(string)
      webhook_properties = optional(map(string), {})
      dimensions         = optional(map(object({ operator = optional(string, "Include"), values = list(string) })), {})
      action_group_ids   = optional(list(string))
    })), {})
  })
  default  = {}
  nullable = false
  validation {
    condition     = alltrue([for alert in values(var.monitoring.alerts) : (alert.threshold == null) != (alert.dynamic_threshold == null)])
    error_message = "Each alert requires either threshold or dynamic_threshold."
  }
}

variable "autoscale" {
  description = "Optional Azure Monitor CPU scaling. Leave worker_count unset so Azure controls capacity."
  type = object({
    minimum                 = number
    maximum                 = number
    default                 = number
    cpu_scale_out_threshold = optional(number, 75)
    cpu_scale_in_threshold  = optional(number, 30)
  })
  default = null
  validation {
    condition = var.autoscale == null ? true : (
      !var.premium_plan_auto_scale_enabled && var.worker_count == null &&
      can(regex("^(S[123]|P[0-9]|I[0-9])", var.sku_name))
    )
    error_message = "Monitor autoscale requires Standard, Premium or Isolated, with worker_count omitted and automatic scaling disabled."
  }
  validation {
    condition = var.autoscale == null ? true : try(
      var.autoscale.minimum >= (var.zone_balancing_enabled ? 2 : 1) &&
      var.autoscale.cpu_scale_in_threshold >= 0 &&
      var.autoscale.cpu_scale_in_threshold < var.autoscale.cpu_scale_out_threshold &&
    var.autoscale.cpu_scale_out_threshold <= 100, false)
    error_message = "Use at least one worker (two for zone balancing) and 0 <= scale-in < scale-out <= 100."
  }
}
