# Terraform handles multiple providers by downloading each provider plugin
# separately during `terraform init`. Each provider has its own authentication
# block and manages its own API calls independently. Resources are linked to
# providers via the source string (e.g. hashicorp/azurerm).

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    azurerm = {
      source  = "hashicorp/azurerm"
      version = "~> 3.90"
    }
    google = {
      source  = "hashicorp/google"
      version = "~> 5.20"
    }
    snowflake = {
      source  = "Snowflake-Labs/snowflake"
      version = "~> 0.87"
    }
  }

  # Remote backend — one state file per environment using workspace key
  # Change bucket name to your actual Azure storage account container
  backend "azurerm" {
    resource_group_name  = "rideco-tfstate-rg"
    storage_account_name = "ridecotfstate"
    container_name       = "tfstate"
    key                  = "rideco.terraform.tfstate"
    # In CI/CD we override `key` per environment:
    # dev:     -backend-config="key=dev.tfstate"
    # staging: -backend-config="key=staging.tfstate"
    # prod:    -backend-config="key=prod.tfstate"
  }
}

# Azure provider — reads credentials from environment variables:
# ARM_CLIENT_ID, ARM_CLIENT_SECRET, ARM_TENANT_ID, ARM_SUBSCRIPTION_ID
provider "azurerm" {
  features {}
}

# GCP provider — reads from GOOGLE_APPLICATION_CREDENTIALS env var
# pointing to your service account JSON key file
provider "google" {
  project = var.gcp_project_id
  region  = var.gcp_region
}

# Snowflake provider
# Modern org/account URL format (bofjzyw-qe76139) ensures reliable authentication
provider "snowflake" {
  organization_name = "bofjzyw"
  account_name      = "qe76139"
  username          = var.snowflake_username
  password          = var.snowflake_password
  role              = "ACCOUNTADMIN"
}
