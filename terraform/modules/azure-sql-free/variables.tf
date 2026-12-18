variable "name" {
  description = "Server name prefix. A random suffix is added because Azure SQL server names are global (name.database.windows.net)."
  type        = string
}

variable "resource_group" {
  description = "Existing resource group (created by bootstrap/azure). The deployer's role is scoped to it."
  type        = string
}

variable "location" {
  description = "Azure region. All free-offer databases of a subscription must be in the same region. Changing it replaces everything."
  type        = string
}

variable "database_name" {
  description = "Database name. Changing it replaces the database (data lost)."
  type        = string
}

variable "admin_user" {
  description = "SQL admin login. Its password goes to GCP Secret Manager."
  type        = string
  default     = "sqladmin"
}

variable "max_size_gb" {
  description = "Data size limit. The free offer includes 32 GB."
  type        = number
  default     = 32

  validation {
    condition     = var.max_size_gb >= 1 && var.max_size_gb <= 32
    error_message = "max_size_gb must be between 1 and 32 to stay inside the free offer."
  }
}

variable "auto_pause_delay_minutes" {
  description = "Idle minutes before the database pauses (compute stops being counted). Minimum 15."
  type        = number
  default     = 60

  validation {
    condition     = var.auto_pause_delay_minutes >= 15
    error_message = "auto_pause_delay_minutes must be at least 15 (-1 disables auto-pause, which wastes the free allowance)."
  }
}

variable "free_limit_exhaustion_behavior" {
  description = "AutoPause: when the 100,000 free vCore-seconds of the month are used, the database pauses until the 1st (never billed). BillOverUsage: keeps running and bills the extra."
  type        = string
  default     = "AutoPause"

  validation {
    condition     = contains(["AutoPause", "BillOverUsage"], var.free_limit_exhaustion_behavior)
    error_message = "free_limit_exhaustion_behavior must be AutoPause or BillOverUsage."
  }
}

variable "allowed_ips" {
  description = "Firewall rules, name => public IPv4. Empty: nobody can connect."
  type        = map(string)
  default     = {}
}

variable "project_id" {
  description = "GCP project whose Secret Manager stores the admin password (same place as the Cloud SQL passwords)."
  type        = string
}

variable "tags" {
  type    = map(string)
  default = {}
}
