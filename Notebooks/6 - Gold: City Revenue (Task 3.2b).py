# Notebook: 06_gold_city_revenue
# One row per city per day

from pyspark.sql.functions import (
    col, count, sum, avg, round, when, max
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

# ── Aggregate per city per day ────────────────────────────────────────────────
city_revenue = trips_silver.groupBy(
    col("pickup_city").alias("city"),
    col("trip_date").alias("date")
).agg(
    count("trip_id")                                        .alias("total_trips"),
    count(when(col("status") == "Completed", 1))            .alias("completed_trips"),
    count(when(col("is_surge") == True, 1))                 .alias("surge_trips"),
    round(sum("total_fare"), 2)                             .alias("total_revenue"),
    round(sum(when(col("is_surge") == True,
                   col("total_fare"))), 2)                  .alias("surge_revenue"),
    round(avg("total_fare"), 2)                             .alias("avg_fare"),
    round(avg("trip_duration_min"), 2)                      .alias("avg_trip_duration_min"),
    round(avg("distance_km"), 2)                            .alias("avg_distance_km"),
    round(avg("surge_multiplier"), 4)                       .alias("avg_surge_multiplier")
)

# ── Write to Gold Delta ───────────────────────────────────────────────────────
city_revenue.write.format("delta").mode("overwrite") \
    .save(f"{gold_path}/rideco/city_revenue")

print(f"Gold city_revenue written: {city_revenue.count()} rows")
city_revenue.show(5)