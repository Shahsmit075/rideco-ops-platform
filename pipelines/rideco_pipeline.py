import apache_beam as beam
from apache_beam.options.pipeline_options import PipelineOptions, GoogleCloudOptions, StandardOptions
from apache_beam.io.gcp.bigquery import WriteToBigQuery, BigQueryDisposition
import argparse

# ── BigQuery schema ───────────────────────────────────────────────────────────

CITY_MARKET_SCHEMA = {
    "fields": [
        {"name": "city",                  "type": "STRING",  "mode": "REQUIRED"},
        {"name": "year",                  "type": "INTEGER", "mode": "REQUIRED"},
        {"name": "month",                 "type": "INTEGER", "mode": "REQUIRED"},
        {"name": "total_monthly_revenue", "type": "FLOAT",   "mode": "NULLABLE"},
        {"name": "total_trips",           "type": "INTEGER", "mode": "NULLABLE"},
        {"name": "avg_daily_trips",       "type": "FLOAT",   "mode": "NULLABLE"},
        {"name": "peak_surge_multiplier", "type": "FLOAT",   "mode": "NULLABLE"},
        {"name": "surge_revenue_share",   "type": "FLOAT",   "mode": "NULLABLE"},
        {"name": "active_driver_count",   "type": "INTEGER", "mode": "NULLABLE"},
        {"name": "avg_driver_rating",     "type": "FLOAT",   "mode": "NULLABLE"},
    ]
}

# ── Helper functions ──────────────────────────────────────────────────────────

def parse_city_revenue(record):
    try:
        date_val = str(record.get("date", ""))
        if len(date_val) >= 7:
            year  = int(date_val[:4])
            month = int(date_val[5:7])
        else:
            year, month = 0, 0

        key = (record.get("city", "UNKNOWN"), year, month)
        return (key, {
            "total_revenue":        float(record.get("total_revenue", 0) or 0),
            "surge_revenue":        float(record.get("surge_revenue", 0) or 0),
            "total_trips":          int(record.get("total_trips", 0) or 0),
            "avg_surge_multiplier": float(record.get("avg_surge_multiplier", 1) or 1),
        })
    except Exception:
        return None

def parse_driver_kpis(record):
    try:
        key = (
            record.get("city", "UNKNOWN"),
            int(record.get("year", 0) or 0),
            int(record.get("month", 0) or 0)
        )
        return (key, {
            "driver_id":         record.get("driver_id"),
            "completed_trips":   int(record.get("completed_trips", 0) or 0),
            "avg_driver_rating": float(record.get("avg_driver_rating", 0) or 0),
        })
    except Exception:
        return None

# ── Aggregation DoFns ─────────────────────────────────────────────────────────

class AggregateCityRevenue(beam.DoFn):
    def process(self, element):
        key, records = element
        city, year, month = key
        records = list(records)

        total_revenue  = sum(r["total_revenue"]  for r in records)
        surge_revenue  = sum(r["surge_revenue"]  for r in records)
        total_trips    = sum(r["total_trips"]    for r in records)
        days           = len(records)
        peak_surge     = max((r["avg_surge_multiplier"] for r in records), default=1.0)
        surge_share    = (surge_revenue / total_revenue) if total_revenue > 0 else 0.0
        avg_daily      = (total_trips / days) if days > 0 else 0.0

        yield (key, {
            "city":                  city,
            "year":                  year,
            "month":                 month,
            "total_monthly_revenue": round(total_revenue, 2),
            "total_trips":           total_trips,
            "avg_daily_trips":       round(avg_daily, 2),
            "peak_surge_multiplier": round(peak_surge, 4),
            "surge_revenue_share":   round(surge_share, 4),
        })

class AggregateDriverKpis(beam.DoFn):
    def process(self, element):
        key, records = element
        records = list(records)
        active  = [r for r in records if r["completed_trips"] > 0]
        ratings = [r["avg_driver_rating"] for r in records if r["avg_driver_rating"] > 0]

        yield (key, {
            "active_driver_count": len(active),
            "avg_driver_rating":   round(sum(ratings) / len(ratings), 4) if ratings else 0.0,
        })

class MergeAndFormat(beam.DoFn):
    def process(self, element):
        key, grouped = element
        city_data   = list(grouped["city"])
        driver_data = list(grouped["driver"])

        if not city_data:
            return  # bare return — skip, no yield needed

        base   = city_data[0]
        driver = driver_data[0] if driver_data else {}

        yield {
            "city":                  base.get("city"),
            "year":                  base.get("year"),
            "month":                 base.get("month"),
            "total_monthly_revenue": base.get("total_monthly_revenue"),
            "total_trips":           base.get("total_trips"),
            "avg_daily_trips":       base.get("avg_daily_trips"),
            "peak_surge_multiplier": base.get("peak_surge_multiplier"),
            "surge_revenue_share":   base.get("surge_revenue_share"),
            "active_driver_count":   driver.get("active_driver_count", 0),
            "avg_driver_rating":     driver.get("avg_driver_rating", 0.0),
        }

# ── Main pipeline ─────────────────────────────────────────────────────────────

def run(argv=None):
    parser = argparse.ArgumentParser()
    parser.add_argument("--project",    required=True,  help="GCP project ID")
    parser.add_argument("--bucket",     required=True,  help="GCS bucket name (no gs://)")
    parser.add_argument("--bq_dataset", default="rideco_analytics")
    parser.add_argument("--bq_table",   default="city_market_monthly")
    parser.add_argument("--region",     default="us-central1")
    parser.add_argument("--runner",     default="DirectRunner")
    known_args, pipeline_args = parser.parse_known_args(argv)

    # ── Explicitly inject project into pipeline_args ──────────────────────────
    # This ensures GoogleCloudOptions picks up the project correctly
    pipeline_args.extend([
        f"--project={known_args.project}",
        f"--temp_location=gs://{known_args.bucket}/temp",
        f"--staging_location=gs://{known_args.bucket}/staging",
    ])

    options = PipelineOptions(pipeline_args)

    # ── Set GCP options explicitly ────────────────────────────────────────────
    gcp_opts = options.view_as(GoogleCloudOptions)
    gcp_opts.project          = known_args.project
    gcp_opts.region           = known_args.region
    gcp_opts.staging_location = f"gs://{known_args.bucket}/staging"
    gcp_opts.temp_location    = f"gs://{known_args.bucket}/temp"

    if known_args.runner == "DataflowRunner":
        options.view_as(StandardOptions).runner = "DataflowRunner"

    # ── GCS input paths — fixed to match your actual folder structure ─────────
    city_gcs   = f"gs://{known_args.bucket}/gold/rideco/city_revenue/"
    driver_gcs = f"gs://{known_args.bucket}/gold/rideco/driver_kpis/"

    # ── BQ destination as string with explicit project ────────────────────────
    bq_dest = f"{known_args.bq_dataset}.{known_args.bq_table}"

    with beam.Pipeline(options=options) as p:

        city_agg = (
            p
            | "ReadCityRevenue"  >> beam.io.ReadFromParquet(city_gcs)
            | "ParseCityRevenue" >> beam.Map(parse_city_revenue)
            | "FilterNoneCR"     >> beam.Filter(lambda x: x is not None)
            | "GroupCityRevenue" >> beam.GroupByKey()
            | "AggregateCR"      >> beam.ParDo(AggregateCityRevenue())
        )

        driver_agg = (
            p
            | "ReadDriverKpis"   >> beam.io.ReadFromParquet(driver_gcs)
            | "ParseDriverKpis"  >> beam.Map(parse_driver_kpis)
            | "FilterNoneDK"     >> beam.Filter(lambda x: x is not None)
            | "GroupDriverKpis"  >> beam.GroupByKey()
            | "AggregateDK"      >> beam.ParDo(AggregateDriverKpis())
        )

        merged = (
            {"city": city_agg, "driver": driver_agg}
            | "CoGroupByKey" >> beam.CoGroupByKey()
            | "MergeRows"    >> beam.ParDo(MergeAndFormat())
        )

        merged | "WriteToBigQuery" >> WriteToBigQuery(
            table=f"{known_args.project}:rideco_analytics.city_market_monthly",
            schema=CITY_MARKET_SCHEMA,
            write_disposition=BigQueryDisposition.WRITE_TRUNCATE,
            create_disposition=BigQueryDisposition.CREATE_IF_NEEDED,
            custom_gcs_temp_location=f"gs://{known_args.bucket}/temp",
        )
if __name__ == "__main__":
    run()
