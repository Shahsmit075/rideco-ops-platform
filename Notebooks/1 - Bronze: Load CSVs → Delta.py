# Notebook: 01_bronze_raw_to_delta
# Reads raw CSVs from bronze/raw/ and saves as Delta in bronze/batch_delta/

storage_account_name = "ridecoadlsdev"
storage_key = dbutils.secrets.get(scope="rideco-scope", key="adls-storage-key")
spark.conf.set(
    f"fs.azure.account.key.{storage_account_name}.dfs.core.windows.net",
    storage_key
)

bronze_raw   = f"abfss://bronze@{storage_account_name}.dfs.core.windows.net/raw"
bronze_delta = f"abfss://bronze@{storage_account_name}.dfs.core.windows.net/batch_delta"

# ── Load each CSV and save as Delta ──────────────────────────────────────────

# Drivers
drivers_df = spark.read.option("header", True).option("inferSchema", True) \
    .csv(f"{bronze_raw}/drivers.csv")
drivers_df.write.format("delta").mode("overwrite") \
    .save(f"{bronze_delta}/drivers")
print(f"Drivers loaded: {drivers_df.count()} rows")

# Trips
trips_df = spark.read.option("header", True).option("inferSchema", True) \
    .csv(f"{bronze_raw}/trips.csv")
trips_df.write.format("delta").mode("overwrite") \
    .save(f"{bronze_delta}/trips")
print(f"Trips loaded: {trips_df.count()} rows")

# Ratings
ratings_df = spark.read.option("header", True).option("inferSchema", True) \
    .csv(f"{bronze_raw}/ratings.csv")
ratings_df.write.format("delta").mode("overwrite") \
    .save(f"{bronze_delta}/ratings")
print(f"Ratings loaded: {ratings_df.count()} rows")

# Pricing
pricing_df = spark.read.option("header", True).option("inferSchema", True) \
    .csv(f"{bronze_raw}/pricing.csv")
pricing_df.write.format("delta").mode("overwrite") \
    .save(f"{bronze_delta}/pricing")
print(f"Pricing loaded: {pricing_df.count()} rows")

print("Bronze Delta tables created successfully.")