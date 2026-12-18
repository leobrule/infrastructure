terraform {
  required_version = ">= 1.14.0"

  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 8.8"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.7"
    }
    azapi = {
      source  = "Azure/azapi"
      version = "~> 2.14"
    }
  }
}

provider "google" {
  project = var.project_id
  region  = var.region
}

# Azure: credentials come from ARM_* environment variables (OIDC in GitHub
# Actions; see bootstrap/azure). Nothing Azure is contacted while
# azure_sql_enabled = false.
provider "azapi" {}
