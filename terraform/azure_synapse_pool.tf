# ── Synapse Dedicated SQL Pool ────────────────────────────────────────────────
resource "azurerm_synapse_sql_pool" "rideco" {
  name                 = "RideCoPool"
  synapse_workspace_id = azurerm_synapse_workspace.rideco.id
  sku_name             = "DW100c"   # minimum SKU for development
  create_mode          = "Default"

  tags = local.tags

  # prevent_destroy stops `terraform apply` from deleting this resource
  # even if you remove it from the config or change the workspace.
  # This protects production data warehouses from accidental deletion.
  # Remove this block ONLY when you intentionally want to decommission
  # the pool (e.g. end of project), and only after backing up all data.
  lifecycle {
    prevent_destroy = true
  }
}
