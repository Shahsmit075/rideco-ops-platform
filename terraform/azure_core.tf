# ── Resource Group ────────────────────────────────────────────────────────────
resource "azurerm_resource_group" "rideco" {
  name     = "${local.resource_prefix}-rg"
  location = "East US2"
  tags     = local.tags   # <-- this is how locals.tags is referenced
}

# ── ADLS Gen2 Storage Account ─────────────────────────────────────────────────
# is_hns_enabled = true enables the hierarchical namespace (HNS)
# which is what makes it a Data Lake (ADLS Gen2) rather than plain Blob Storage
resource "azurerm_storage_account" "adls" {
  name                     = "${local.project}adls${local.environment}"  # must be globally unique, no hyphens
  resource_group_name      = azurerm_resource_group.rideco.name
  location                 = azurerm_resource_group.rideco.location
  account_tier             = "Standard"
  account_replication_type = "LRS"
  account_kind             = "StorageV2"
  is_hns_enabled           = true   # this is what enables ADLS Gen2

  tags = local.tags
}

# ── Four containers in ADLS Gen2 ──────────────────────────────────────────────
resource "azurerm_storage_container" "bronze" {
  name                  = "bronze"
  storage_account_name  = azurerm_storage_account.adls.name
  container_access_type = "private"
}

resource "azurerm_storage_container" "silver" {
  name                  = "silver"
  storage_account_name  = azurerm_storage_account.adls.name
  container_access_type = "private"
}

resource "azurerm_storage_container" "gold" {
  name                  = "gold"
  storage_account_name  = azurerm_storage_account.adls.name
  container_access_type = "private"
}

resource "azurerm_storage_container" "archive" {
  name                  = "archive"
  storage_account_name  = azurerm_storage_account.adls.name
  container_access_type = "private"
}

# ── Azure Data Factory ─────────────────────────────────────────────────────────
# identity block with type = "SystemAssigned" tells Azure to automatically
# create and manage a managed identity for this ADF instance.
# This identity is then used to access ADLS, Key Vault, etc. without passwords.
resource "azurerm_data_factory" "rideco" {
  name                = "${local.resource_prefix}-adf"
  location            = azurerm_resource_group.rideco.location
  resource_group_name = azurerm_resource_group.rideco.name

  identity {
    type = "SystemAssigned"
  }

  tags = local.tags
}

# Grant ADF's managed identity access to the ADLS storage account
resource "azurerm_role_assignment" "adf_adls_access" {
  scope                = azurerm_storage_account.adls.id
  role_definition_name = "Storage Blob Data Contributor"
  principal_id         = azurerm_data_factory.rideco.identity[0].principal_id
}

# ── Synapse Workspace ─────────────────────────────────────────────────────────
resource "azurerm_synapse_workspace" "rideco" {
  name                                 = "${local.resource_prefix}-synapse"
  resource_group_name                  = azurerm_resource_group.rideco.name
  location                             = "Central India"
  storage_data_lake_gen2_filesystem_id = azurerm_storage_data_lake_gen2_filesystem.synapse.id
  sql_administrator_login              = var.synapse_sql_admin_login
  sql_administrator_login_password     = var.synapse_sql_admin_password

  identity {
    type = "SystemAssigned"
  }

  tags = local.tags
}

# Synapse needs its own filesystem in ADLS
resource "azurerm_storage_data_lake_gen2_filesystem" "synapse" {
  name               = "synapse"
  storage_account_id = azurerm_storage_account.adls.id
}
