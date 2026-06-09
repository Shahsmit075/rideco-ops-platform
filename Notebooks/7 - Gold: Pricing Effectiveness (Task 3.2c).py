# Notebook: 07_gold_pricing_effectiveness
# One row per vehicle_type per city

from pyspark.sql.functions import (
    col, count, avg, round, when, sum
)

storage_account_name = "ridecoadlsdev"
storage_key = dbutils.secrets.get(scope="rideco-scope", key="adls-storage-key")
spark.conf.set(
    f"fs.azure.account.key.{storage_account_name}.dfs.core.windows.net",
    storage_key
)

silver_path = f"abfss://silver@{storage_account_name}.dfs.core.windows.net"
gold_path   = f"abfss://gold@{storage_account_name}.dfs.core.windows.net"

trips_silver = spark.read.format("delta").load(f"{silver_path}/trips")

# ── Aggregate per vehicle_type per city ───────────────────────────────────────
pricing_eff = trips_silver \
    .filter(col("status") == "Completed") \
    .groupBy(
        col("vehicle_type"),
        col("pickup_city").alias("city")
    ).agg(
        count(when(col("is_surge") == True,  1))    .alias("trips_with_surge"),
        count(when(col("is_surge") == False, 1))    .alias("trips_without_surge"),
        round(avg(when(col("is_surge") == True,
                       col("total_fare"))), 2)      .alias("avg_fare_surge"),
        round(avg(when(col("is_surge") == False,
                       col("total_fare"))), 2)      .alias("avg_fare_no_surge"),
        round(avg(when(col("is_surge") == True,
                       col("driver_rating"))), 4)   .alias("avg_driver_rating_during_surge"),
        round(avg(when(col("is_surge") == False,
                       col("driver_rating"))), 4)   .alias("avg_driver_rating_no_surge")
    ) \
    .withColumn(
        "revenue_uplift_pct",                       # % revenue increase from surge
        round(
            (col("avg_fare_surge") - col("avg_fare_no_surge")) /
            col("avg_fare_no_surge") * 100, 2
        )
    )

# ── Write to Gold Delta ───────────────────────────────────────────────────────
pricing_eff.write.format("delta").mode("overwrite") \
    .save(f"{gold_path}/rideco/pricing_effectiveness")

print(f"Gold pricing_effectiveness written: {pricing_eff.count()} rows")
pricing_eff.show(5)