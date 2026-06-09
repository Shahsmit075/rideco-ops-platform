# Notebook: 02_silver_trips
# Bronze → Silver transformation for trips

from pyspark.sql.functions import (
    col, to_timestamp, to_date, hour, dayofweek, round, lit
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
trips_bronze = spark.read.format("delta").load(f"{bronze_delta}/trips")

# ── Transformations ───────────────────────────────────────────────────────────
trips_silver = trips_bronze \
    .withColumn(
        "trip_start_time",                          # cast STRING → Timestamp
        to_timestamp(col("trip_start_time"), "yyyy-MM-dd'T'HH:mm:ss")
    ) \
    .withColumn(
        "trip_date",                                # extract DATE
        to_date(col("trip_start_time"))
    ) \
    .withColumn(
        "trip_hour",                                # extract hour as INTEGER
        hour(col("trip_start_time")).cast("integer")
    ) \
    .withColumn(
        "trip_day_of_week",                         # 1=Sunday, 7=Saturday in Spark
        dayofweek(col("trip_start_time")).cast("integer")
    ) \
    .withColumn(
        "driver_earnings",                          # 75% payout to driver
        round(col("total_fare") * lit(0.75), 2)
    ) \
    .filter(col("status") != "In Progress")         # remove in-progress trips

# ── Write to Silver Delta ─────────────────────────────────────────────────────
trips_silver.write.format("delta").mode("overwrite") \
    .save(f"{silver_path}/trips")

print(f"Silver trips written: {trips_silver.count()} rows")
trips_silver.printSchema()