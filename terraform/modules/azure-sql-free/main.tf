# Azure SQL Database on the free offer: serverless General Purpose Gen5,
# 100,000 vCore-seconds + 32 GB data + 32 GB backup per month, at no cost.
#
# azapi, not azurerm: azurerm (5.x) has no setting for the free offer yet.
# The free offer can only be chosen when the database is CREATED; an existing
# database can't be converted to it. Up to 10 free databases per subscription.

data "azapi_client_config" "current" {}

locals {
  resource_group_id = "${data.azapi_client_config.current.subscription_resource_id}/resourceGroups/${var.resource_group}"
  server_name       = "${var.name}-${random_id.server.hex}"
  api               = "2023-08-01"
}

# New suffix (so a new server name) whenever the region changes: Azure keeps
# a server name tied to the region of a failed or deleted server for a while,
# so reusing the name in another region fails with InvalidResourceLocation.
resource "random_id" "server" {
  byte_length = 3

  keepers = {
    location = var.location
  }
}

# Azure SQL wants 3 of 4 character classes.
resource "random_password" "admin" {
  length           = 24
  special          = true
  override_special = "-_=+.:"
  min_lower        = 1
  min_upper        = 1
  min_numeric      = 1
}

# --- Logical server --------------------------------------------------------------

resource "azapi_resource" "server" {
  type      = "Microsoft.Sql/servers@${local.api}"
  name      = local.server_name
  parent_id = local.resource_group_id
  location  = var.location
  tags      = var.tags

  body = {
    properties = {
      administratorLogin  = var.admin_user
      version             = "12.0"
      minimalTlsVersion   = "1.2"
      publicNetworkAccess = "Enabled" # but no firewall rule unless allowed_ips is set
    }
  }

  # Write-only: sent to Azure, not kept in this resource's state.
  sensitive_body = {
    properties = {
      administratorLoginPassword = random_password.admin.result
    }
  }

  response_export_values = ["properties.fullyQualifiedDomainName"]
}

resource "azapi_resource" "firewall" {
  for_each = var.allowed_ips

  type      = "Microsoft.Sql/servers/firewallRules@${local.api}"
  name      = each.key
  parent_id = azapi_resource.server.id

  body = {
    properties = {
      startIpAddress = each.value
      endIpAddress   = each.value
    }
  }
}

# --- Database (free offer) -------------------------------------------------------

resource "azapi_resource" "database" {
  type      = "Microsoft.Sql/servers/databases@${local.api}"
  name      = var.database_name
  parent_id = azapi_resource.server.id
  location  = var.location
  tags      = var.tags

  body = {
    sku = {
      name     = "GP_S_Gen5"
      tier     = "GeneralPurpose"
      family   = "Gen5"
      capacity = 2 # max vCores while running
    }
    properties = {
      useFreeLimit                     = true
      freeLimitExhaustionBehavior      = var.free_limit_exhaustion_behavior
      autoPauseDelay                   = var.auto_pause_delay_minutes
      minCapacity                      = 0.5
      maxSizeBytes                     = var.max_size_gb * 1024 * 1024 * 1024
      requestedBackupStorageRedundancy = "Local"
      zoneRedundant                    = false
    }
  }
}

# --- Admin password in GCP Secret Manager (same place as the Cloud SQL ones) -----

resource "google_secret_manager_secret" "admin" {
  project   = var.project_id
  secret_id = "${var.name}-${var.admin_user}-password"
  labels    = var.tags

  replication {
    auto {}
  }
}

resource "google_secret_manager_secret_version" "admin" {
  secret      = google_secret_manager_secret.admin.id
  secret_data = random_password.admin.result
}
