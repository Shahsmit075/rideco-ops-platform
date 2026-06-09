USE DATABASE RIDECO;
USE SCHEMA OPS;
USE WAREHOUSE RIDECO_WH;

-- ── TRIPS ─────────────────────────────────────────────────────────
CREATE OR REPLACE TABLE TRIPS (
    trip_id             VARCHAR(50)    NOT NULL PRIMARY KEY,
    driver_id           VARCHAR(50),
    rider_id            VARCHAR(50),
    pickup_city         VARCHAR(100),
    pickup_lat          DECIMAL(10,6),
    pickup_lon          DECIMAL(10,6),
    dropoff_lat         DECIMAL(10,6),
    dropoff_lon         DECIMAL(10,6),
    trip_start_time     TIMESTAMP_NTZ,
    trip_date           DATE,
    trip_hour           INTEGER,
    trip_day_of_week    INTEGER,
    trip_duration_min   INTEGER,
    distance_km         DECIMAL(10,2),
    vehicle_type        VARCHAR(50),
    status              VARCHAR(50),
    base_fare           DECIMAL(10,2),
    surge_multiplier    DECIMAL(5,2),
    total_fare          DECIMAL(10,2),
    tip_amount          DECIMAL(10,2),
    driver_rating       DECIMAL(3,2),
    rider_rating        DECIMAL(3,2),
    payment_method      VARCHAR(50),
    is_surge            BOOLEAN,
    driver_earnings     DECIMAL(10,2)
);

-- ── DRIVERS ───────────────────────────────────────────────────────
CREATE OR REPLACE TABLE DRIVERS (
    driver_id           VARCHAR(50)    NOT NULL PRIMARY KEY,
    first_name          VARCHAR(100),
    last_name           VARCHAR(100),
    city                VARCHAR(100),
    vehicle_type        VARCHAR(50),
    vehicle_year        INTEGER,
    license_plate       VARCHAR(20),
    rating              DECIMAL(3,2),
    total_trips         INTEGER,
    join_date           DATE,
    is_active           BOOLEAN,
    acceptance_rate     DECIMAL(5,4),
    cancellation_rate   DECIMAL(5,4),
    years_on_platform   DECIMAL(5,2),
    performance_tier    VARCHAR(20)
);

-- ── RATINGS ───────────────────────────────────────────────────────
CREATE OR REPLACE TABLE RATINGS (
    rating_id               VARCHAR(50)  NOT NULL PRIMARY KEY,
    trip_id                 VARCHAR(50),
    driver_id               VARCHAR(50),
    rider_id                VARCHAR(50),
    rating_by               VARCHAR(20),
    rating_value            DECIMAL(3,2),
    review_text             VARCHAR(1000),
    cleanliness_score       INTEGER,
    punctuality_score       INTEGER,
    communication_score     INTEGER,
    rating_timestamp        TIMESTAMP_NTZ,
    pickup_city             VARCHAR(100),
    vehicle_type            VARCHAR(50)
);

-- ── PRICING ───────────────────────────────────────────────────────
CREATE OR REPLACE TABLE PRICING (
    pricing_id          VARCHAR(50)    NOT NULL PRIMARY KEY,
    vehicle_type        VARCHAR(50),
    city                VARCHAR(100),
    base_fare           DECIMAL(10,2),
    per_km_rate         DECIMAL(10,4),
    per_minute_rate     DECIMAL(10,4),
    surge_multiplier    DECIMAL(5,2),
    minimum_fare        DECIMAL(10,2),
    cancellation_fee    DECIMAL(10,2),
    effective_from      DATE,
    effective_to        DATE
);


-- ── DRIVER_KPIS ───────────────────────────────────────────────────
CREATE OR REPLACE TABLE DRIVER_KPIS (
    driver_id               VARCHAR(50),
    performance_tier        VARCHAR(20),
    city                    VARCHAR(100),
    year                    INTEGER,
    month                   INTEGER,
    total_trips             INTEGER,
    completed_trips         INTEGER,
    cancellation_rate       DECIMAL(5,4),
    avg_fare                DECIMAL(10,2),
    total_earnings          DECIMAL(12,2),
    avg_driver_rating       DECIMAL(4,3),
    avg_cleanliness_score   DECIMAL(4,3),
    avg_punctuality_score   DECIMAL(4,3),
    avg_communication_score DECIMAL(4,3)
);

-- ── CITY_REVENUE ──────────────────────────────────────────────────
CREATE OR REPLACE TABLE CITY_REVENUE (
    city                    VARCHAR(100),
    date                    DATE,
    total_trips             INTEGER,
    completed_trips         INTEGER,
    surge_trips             INTEGER,
    total_revenue           DECIMAL(12,2),
    surge_revenue           DECIMAL(12,2),
    avg_fare                DECIMAL(10,2),
    avg_trip_duration_min   DECIMAL(8,2),
    avg_distance_km         DECIMAL(8,2),
    avg_surge_multiplier    DECIMAL(5,4)
);

-- ── PRICING_EFFECTIVENESS ─────────────────────────────────────────
CREATE OR REPLACE TABLE PRICING_EFFECTIVENESS (
    vehicle_type                    VARCHAR(50),
    city                            VARCHAR(100),
    trips_with_surge                INTEGER,
    trips_without_surge             INTEGER,
    avg_fare_surge                  DECIMAL(10,2),
    avg_fare_no_surge               DECIMAL(10,2),
    revenue_uplift_pct              DECIMAL(8,2),
    avg_driver_rating_during_surge  DECIMAL(4,3),
    avg_driver_rating_no_surge      DECIMAL(4,3)
);