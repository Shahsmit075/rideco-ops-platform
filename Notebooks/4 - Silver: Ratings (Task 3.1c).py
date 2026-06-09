# Notebook: 04_silver_ratings
# Bronze → Silver for ratings, enriched with pickup_city and vehicle_type from trips

from pyspark.sql.functions import col, to_timestamp

storage_account_name = "ridecoadlsdev"
storage_key = dbutils.secrets.get(scope="rideco-scope", key="adls-storage-key")
spark.conf.set(
    f"fs.azure.account.key.{storage_account_name}.dfs.core.windows.net",
    storage_key
)

bronze_delta = f"abfss://bronze@{storage_account_name}.dfs.core.windows.net/batch_delta"
silver_path  = f"abfss://silver@{storage_account_name}.dfs.core.windows.net"

# ── Read ratings from Bronze Delta ───────────────────────────────────────────
ratings_bronze = spark.read.format("delta").load(f"{bronze_delta}/ratings") \
    .withColumn(
        "rating_timestamp",
        to_timestamp(col("rating_timestamp"), "yyyy-MM-dd'T'HH:mm:ss")
    )

# ── Read trips from Silver (already transformed) ──────────────────────────────
# We use Silver trips (not bronze) because it has clean types
trips_silver = spark.read.format("delta").load(f"{silver_path}/trips") \
    .select("trip_id", "pickup_city", "vehicle_type")   # only columns we need

# ── Join ratings with trips to enrich with pickup_city and vehicle_type ───────
ratings_silver = ratings_bronze.join(
    trips_silver,
    on="trip_id",
    how="left"      # left join so ratings without matching trip are kept
)

# ── Write to Silver Delta ─────────────────────────────────────────────────────
ratings_silver.write.format("delta").mode("overwrite") \
    .save(f"{silver_path}/ratings")

print(f"Silver ratings written: {ratings_silver.count()} rows")
ratings_silver.select(
    "rating_id", "trip_id", "rating_value",
    "pickup_city", "vehicle_type"
).show(10)