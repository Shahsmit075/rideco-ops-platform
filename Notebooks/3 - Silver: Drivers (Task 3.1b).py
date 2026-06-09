# Notebook: 03_silver_drivers
# Bronze → Silver transformation for drivers

from pyspark.sql.functions import (
    col, current_date, datediff, round, when, lit
)

storage_account_name = "ridecoadlsdev"
storage_key = dbutils.secrets.get(scope="rideco-scope", key="adls-storage-key")
spark.conf.set(
    f"fs.azure.account.key.{storage_account_name}.dfs.core.windows.net",
    storage_key
)

bronze_delta = f"abfss://bronze@{storage_account_name}.dfs.core.windows.net/batch_delta"
silver_path  = f"abfss://silver@{storage_account_name}.dfs.core.windows.net"

# ── Read from Bronze Delta ────────────────────────────────────────────────────
drivers_bronze = spark.read.format("delta").load(f"{bronze_delta}/drivers")

# ── Transformations ───────────────────────────────────────────────────────────
drivers_silver = drivers_bronze \
    .withColumn(
        "join_date",
        col("join_date").cast("date")
    ) \
    .withColumn(
        "years_on_platform",                        # (today - join_date) / 365.25
        round(datediff(current_date(), col("join_date")) / lit(365.25), 2)
    ) \
    .withColumn(
        "performance_tier",                         # Gold/Silver/Bronze based on rating
        when(col("rating") >= 4.7, lit("Gold"))
        .when(col("rating") >= 4.4, lit("Silver"))
        .otherwise(lit("Bronze"))
    )

# ── Write to Silver Delta ─────────────────────────────────────────────────────
drivers_silver.write.format("delta").mode("overwrite") \
    .save(f"{silver_path}/drivers")

print(f"Silver drivers written: {drivers_silver.count()} rows")
drivers_silver.select(
    "driver_id", "city", "rating",
    "years_on_platform", "performance_tier"
).show(10)