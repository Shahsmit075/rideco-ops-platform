# ── GCS Bucket ────────────────────────────────────────────────────────────────
# uniform_bucket_level_access = true disables per-object ACLs.
# All access is controlled through IAM policies only — cleaner and more secure.
resource "google_storage_bucket" "rideco_gold" {
  name          = "${local.resource_prefix}-gold-data"   # must be globally unique
  location      = "US"
  force_destroy = false   # prevents accidental deletion of non-empty bucket

  uniform_bucket_level_access = true

  labels = local.tags
}

# ── BigQuery Dataset ───────────────────────────────────────────────────────────
resource "google_bigquery_dataset" "rideco_analytics" {
  dataset_id    = local.environment == "dev" ? "rideco_analytics" : "rideco_analytics_${local.environment}"
  friendly_name = "RideCo Analytics"
  description   = "Market analysis and rider retention warehouse"
  location      = "US"

  labels = local.tags

  lifecycle {
    ignore_changes = all
  }
}

# ── BigQuery Table: city_summary ───────────────────────────────────────────────
resource "google_bigquery_table" "city_summary" {
  dataset_id = google_bigquery_dataset.rideco_analytics.dataset_id
  table_id   = "city_summary"

  labels = local.tags

  schema = jsonencode([
    { name = "city",                   type = "STRING",  mode = "REQUIRED" },
    { name = "year",                   type = "INTEGER", mode = "REQUIRED" },
    { name = "month",                  type = "INTEGER", mode = "REQUIRED" },
    { name = "total_monthly_revenue",  type = "FLOAT",   mode = "NULLABLE" },
    { name = "total_trips",            type = "INTEGER", mode = "NULLABLE" },
    { name = "avg_daily_trips",        type = "FLOAT",   mode = "NULLABLE" },
    { name = "peak_surge_multiplier",  type = "FLOAT",   mode = "NULLABLE" },
    { name = "surge_revenue_share",    type = "FLOAT",   mode = "NULLABLE" },
    { name = "active_driver_count",    type = "INTEGER", mode = "NULLABLE" },
    { name = "avg_driver_rating",      type = "FLOAT",   mode = "NULLABLE" }
  ])

  lifecycle {
    ignore_changes = all
  }
}

# ── BigQuery Table: driver_performance ────────────────────────────────────────
resource "google_bigquery_table" "driver_performance" {
  dataset_id = google_bigquery_dataset.rideco_analytics.dataset_id
  table_id   = "driver_performance"

  labels = local.tags

  schema = jsonencode([
    { name = "driver_id",          type = "STRING",  mode = "REQUIRED" },
    { name = "city",               type = "STRING",  mode = "NULLABLE" },
    { name = "year",               type = "INTEGER", mode = "NULLABLE" },
    { name = "month",              type = "INTEGER", mode = "NULLABLE" },
    { name = "total_trips",        type = "INTEGER", mode = "NULLABLE" },
    { name = "completed_trips",    type = "INTEGER", mode = "NULLABLE" },
    { name = "cancellation_rate",  type = "FLOAT",   mode = "NULLABLE" },
    { name = "avg_fare",           type = "FLOAT",   mode = "NULLABLE" },
    { name = "total_earnings",     type = "FLOAT",   mode = "NULLABLE" },
    { name = "avg_driver_rating",  type = "FLOAT",   mode = "NULLABLE" },
    { name = "performance_tier",   type = "STRING",  mode = "NULLABLE" }
  ])

  lifecycle {
    ignore_changes = all
  }
}
