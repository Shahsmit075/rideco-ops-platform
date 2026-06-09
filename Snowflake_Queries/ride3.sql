
USE DATABASE RIDECO;
USE SCHEMA OPS;
USE WAREHOUSE RIDECO_WH;

-- ── TRIPS from Silver ─────────────────────────────────────────────
COPY INTO TRIPS
    FROM @adls_silver_stage/trips/
    FILE_FORMAT = (TYPE = PARQUET)
    MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
    ON_ERROR = CONTINUE;

-- -- ── DRIVERS from Silver ───────────────────────────────────────────
COPY INTO DRIVERS
    FROM @adls_silver_stage/drivers/
    FILE_FORMAT = (TYPE = PARQUET)
    MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
    ON_ERROR = CONTINUE;

-- ── RATINGS from Silver ───────────────────────────────────────────
COPY INTO RATINGS
    FROM @adls_silver_stage/ratings/
    FILE_FORMAT = (TYPE = PARQUET)
    MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
    ON_ERROR = CONTINUE;

-- -- ── PRICING from Bronze ───────────────────────────────────────────
COPY INTO PRICING
    FROM @adls_bronze_stage/pricing/
    FILE_FORMAT = (TYPE = PARQUET)
    MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
    ON_ERROR = CONTINUE;



-- ── DRIVER_KPIS from ADLS ──────────────────────────────────────────
COPY INTO DRIVER_KPIS
    FROM @adls_gold_stage/rideco/driver_kpis/
    FILE_FORMAT = (TYPE = PARQUET)
    MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
    ON_ERROR = CONTINUE;

-- ── CITY_REVENUE from GCS ─────────────────────────────────────────
COPY INTO CITY_REVENUE
    FROM @adls_gold_stage/rideco/city_revenue/
    FILE_FORMAT = (TYPE = PARQUET)
    MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
    ON_ERROR = CONTINUE;

-- ── PRICING_EFFECTIVENESS from GCS ───────────────────────────────
COPY INTO PRICING_EFFECTIVENESS
    FROM @adls_gold_stage/rideco/pricing_effectiveness/
    FILE_FORMAT = (TYPE = PARQUET)
    MATCH_BY_COLUMN_NAME = CASE_INSENSITIVE
    ON_ERROR = CONTINUE;


SELECT 'TRIPS' AS table_name, COUNT(*) AS "countsss" FROM TRIPS;

SELECT 'DRIVERS', COUNT(*) FROM DRIVERS;

SELECT 'RATINGS', COUNT(*) FROM RATINGS;

SELECT 'PRICING', COUNT(*) FROM PRICING;

SELECT 'DRIVER_KPIS', COUNT(*) FROM DRIVER_KPIS;

SELECT 'CITY_REVENUE', COUNT(*) FROM CITY_REVENUE;

SELECT 'PRICING_EFFECTIVENESS', COUNT(*) FROM PRICING_EFFECTIVENESS;