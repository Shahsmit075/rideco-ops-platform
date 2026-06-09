resource "snowflake_database" "rideco" {
  name    = local.environment == "dev" ? "RIDECO" : "RIDECO_${upper(local.environment)}"
  comment = "RideCo platform database"
}

# ── Snowflake Schema ──────────────────────────────────────────────────────────
resource "snowflake_schema" "ops" {
  database = snowflake_database.rideco.name
  name     = "OPS"
  comment  = "Operational analytics schema"
}

# ── Snowflake Virtual Warehouse ───────────────────────────────────────────────
resource "snowflake_warehouse" "rideco_wh" {
  name                = local.environment == "dev" ? "RIDECO_WH" : "RIDECO_WH_${upper(local.environment)}"
  warehouse_size      = "X-SMALL"
  auto_suspend        = 120
  auto_resume         = true
  initially_suspended = true
  comment             = "Main compute warehouse for RideCo analytics"
}

# ── Snowflake Role ─────────────────────────────────────────────────────────────
# Using snowflake_account_role (replaces deprecated snowflake_role)
resource "snowflake_account_role" "analyst" {
  name    = local.environment == "dev" ? "ANALYST" : "ANALYST_${upper(local.environment)}"
  comment = "Read-only analytics role for business users"

  lifecycle {
    ignore_changes = all
  }
}

# ── Grant role access to database ────────────────────────────────────────────
resource "snowflake_grant_privileges_to_account_role" "analyst_db" {
  account_role_name = snowflake_account_role.analyst.name
  privileges        = ["USAGE"]
  on_account_object {
    object_type = "DATABASE"
    object_name = snowflake_database.rideco.name
  }
}

# ── Grant role access to schema ───────────────────────────────────────────────
resource "snowflake_grant_privileges_to_account_role" "analyst_schema" {
  account_role_name = snowflake_account_role.analyst.name
  privileges        = ["USAGE"]
  on_schema {
    schema_name = "${snowflake_database.rideco.name}.${snowflake_schema.ops.name}"
  }
}

# ── Grant role access to warehouse ───────────────────────────────────────────
resource "snowflake_grant_privileges_to_account_role" "analyst_warehouse" {
  account_role_name = snowflake_account_role.analyst.name
  privileges        = ["USAGE", "OPERATE"]
  on_account_object {
    object_type = "WAREHOUSE"
    object_name = snowflake_warehouse.rideco_wh.name
  }
}

# ── Snowflake User ─────────────────────────────────────────────────────────────
resource "snowflake_user" "analyst_user" {
  name              = local.environment == "dev" ? "ANALYST_USER" : "ANALYST_USER_${upper(local.environment)}"
  login_name        = local.environment == "dev" ? "analyst_user" : "analyst_user_${lower(local.environment)}"
  display_name      = "RideCo Analyst"
  email             = "analyst@rideco.com"
  default_warehouse = snowflake_warehouse.rideco_wh.name
  default_role      = snowflake_account_role.analyst.name
  default_namespace = "${snowflake_database.rideco.name}.${snowflake_schema.ops.name}"
  must_change_password = false

  lifecycle {
    ignore_changes = all
  }
}

# ── Assign ANALYST role to analyst_user ───────────────────────────────────────
resource "snowflake_grant_account_role" "analyst_to_user" {
  role_name = snowflake_account_role.analyst.name
  user_name = snowflake_user.analyst_user.name
}
