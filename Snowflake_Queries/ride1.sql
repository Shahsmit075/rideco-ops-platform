-- USE DATABASE RIDECO;
-- USE SCHEMA OPS;
-- USE WAREHOUSE RIDECO_WH;

-- -- ── Stage for Silver container ────────────────────────────────────
-- CREATE OR REPLACE STAGE adls_silver_stage
--     URL = 'azure://ridecoadlsdev.blob.core.windows.net/silver'
--     CREDENTIALS = (AZURE_SAS_TOKEN = 'sv=2025-11-05&ss=b&srt=co&sp=rlx&se=2026-04-29T19:16:27Z&st=2026-04-10T11:01:27Z&spr=https&sig=TQo6XWbc%2FGQ6dcZQrmPesUTiG%2Fnu9zictRhMLtOu0ls%3D')
--     FILE_FORMAT = (TYPE = PARQUET);

-- -- ── Stage for Bronze container (for pricing) ──────────────────────
-- CREATE OR REPLACE STAGE adls_bronze_stage
--     URL = 'azure://ridecoadlsdev.blob.core.windows.net/bronze'
--     CREDENTIALS = (AZURE_SAS_TOKEN = 'sv=2025-11-05&ss=b&srt=co&sp=rlx&se=2026-04-29T19:16:27Z&st=2026-04-10T11:01:27Z&spr=https&sig=TQo6XWbc%2FGQ6dcZQrmPesUTiG%2Fnu9zictRhMLtOu0ls%3D')
--     FILE_FORMAT = (TYPE = PARQUET);

-- ── Stage for GCS (already created, for gold tables) ─────────────
-- Keep your existing gcs_gold_stage from earlier

CREATE OR REPLACE STAGE adls_gold_stage
    URL = 'azure://ridecoadlsdev.blob.core.windows.net/gold'
    CREDENTIALS = (AZURE_SAS_TOKEN = 'sv=2025-11-05&ss=b&srt=co&sp=rlx&se=2026-04-29T19:16:27Z&st=2026-04-10T11:01:27Z&spr=https&sig=TQo6XWbc%2FGQ6dcZQrmPesUTiG%2Fnu9zictRhMLtOu0ls%3D')
    FILE_FORMAT = (TYPE = PARQUET);

-- ── Stage for GCS (already created, for gold tables) ─────────────
-- Keep your existing gcs_gold_stage from earlier



-- -- Check silver files are visible
-- LIST @adls_silver_stage/trips/;
-- LIST @adls_silver_stage/drivers/;
-- LIST @adls_silver_stage/ratings/;

-- -- Check bronze pricing files
-- LIST @adls_bronze_stage/pricing/;


