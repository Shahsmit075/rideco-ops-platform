# Notebook: 00_setup_mount
# Run this once to mount ADLS Gen2 to Databricks

# ── Step 1: Get storage account key from Key Vault secret scope ──────────────
# In Databricks: Settings → Secret Scopes → Create → link to Azure Key Vault
# Secret scope name: rideco-scope
# Secret name in Key Vault: adls-storage-key

storage_account_name = "ridecoadlsdev"
secret_scope         = "rideco-scope"
secret_key           = "adls-storage-key"

storage_key = dbutils.secrets.get(
    scope = secret_scope,
    key   = secret_key
)

# ── Step 2: Set Spark config for ADLS access ─────────────────────────────────
spark.conf.set(
    f"fs.azure.account.key.{storage_account_name}.dfs.core.windows.net",
    storage_key
)

# ── Step 3: Define base paths ─────────────────────────────────────────────────
bronze_path = f"abfss://bronze@{storage_account_name}.dfs.core.windows.net"
silver_path = f"abfss://silver@{storage_account_name}.dfs.core.windows.net"
gold_path   = f"abfss://gold@{storage_account_name}.dfs.core.windows.net"

print("Bronze:", bronze_path)
print("Silver:", silver_path)
print("Gold:  ", gold_path)
print("Setup complete.")