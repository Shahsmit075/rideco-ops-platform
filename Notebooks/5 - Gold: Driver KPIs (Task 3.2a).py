# Notebook: 05_gold_driver_kpis
# One row per driver per month

from pyspark.sql.functions import (
    col, year, month, count, sum, avg, round,
    countif, when, lit
)

storage_account_name = "ridecoadlsdev"
storage_key = dbutils.secrets.get(scope="rideco-scope", key="adls-storage-key")
spark.conf.set(
    f"fs.azure.account.key.{storage_account_name}.dfs.core.windows.net",
    storage_key
)

silver_path = f"abfss://silver@{storage_account_name}.dfs.core.windows.net"
gold_path   = f"abfss://gold@{storage_account_name}.dfs.core.windows.net"

# ── Read Silver tables ────────────────────────────────────────────────────────
trips_silver   = spark.read.format("delta").load(f"{silver_path}/trips")
drivers_silver = spark.read.format("delta").load(f"{silver_path}/drivers")
ratings_silver = spark.read.format("delta").load(f"{silver_path}/ratings") \
    .filter(col("rating_by") == "rider")   # only rider→driver ratings

# ── Add year and month to trips ───────────────────────────────────────────────
trips_with_period = trips_silver \
    .withColumn("year",  year(col("trip_date"))) \
    .withColumn("month", month(col("trip_date")))

# ── Aggregate trips per driver per month ─────────────────────────────────────
trips_agg = trips_with_period.groupBy("driver_id", "year", "month").agg(
    count("trip_id")                                    .alias("total_trips"),
    count(when(col("status") == "Completed", 1))        .alias("completed_trips"),
    round(avg("total_fare"), 2)                         .alias("avg_fare"),
    round(sum("driver_earnings"), 2)                    .alias("total_earnings"),
    round(
        count(when(col("status") == "Cancelled", 1)) /
        count("trip_id"), 4
    )                                                   .alias("cancellation_rate")
)

# ── Aggregate ratings per driver per month ────────────────────────────────────
ratings_with_period = ratings_silver \
    .withColumn("year",  year(col("rating_timestamp"))) \
    .withColumn("month", month(col("rating_timestamp")))

ratings_agg = ratings_with_period.groupBy("driver_id", "year", "month").agg(
    round(avg("rating_value"), 4)         .alias("avg_driver_rating"),
    round(avg("cleanliness_score"), 4)    .alias("avg_cleanliness_score"),
    round(avg("punctuality_score"), 4)    .alias("avg_punctuality_score"),
    round(avg("communication_score"), 4)  .alias("avg_communication_score")
)

# ── Join trips agg with driver info and ratings ───────────────────────────────
driver_info = drivers_silver.select(
    "driver_id", "city", "performance_tier"
)

driver_kpis = trips_agg \
    .join(driver_info, on="driver_id", how="left") \
    .join(ratings_agg, on=["driver_id", "year", "month"], how="left") \
    .select(
        "driver_id", "performance_tier", "city",
        "year", "month",
        "total_trips", "completed_trips", "cancellation_rate",
        "avg_fare", "total_earnings",
        "avg_driver_rating",
        "avg_cleanliness_score", "avg_punctuality_score", "avg_communication_score"
    )

# ── Write to Gold Delta ───────────────────────────────────────────────────────
driver_kpis.write.format("delta").mode("overwrite") \
    .save(f"{gold_path}/rideco/driver_kpis")

print(f"Gold driver_kpis written: {driver_kpis.count()} rows")
driver_kpis.show(5)