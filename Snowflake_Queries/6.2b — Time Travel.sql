USE DATABASE RIDECO;
USE SCHEMA OPS;
USE WAREHOUSE RIDECO_WH;

-- Step 1: Insert a bad row
INSERT INTO CITY_REVENUE
    (city, date, total_trips, completed_trips, surge_trips,
     total_revenue, surge_revenue, avg_fare,
     avg_trip_duration_min, avg_distance_km, avg_surge_multiplier)
VALUES
    ('TEST_CITY', '2024-01-01', 999, 999, 999,
     -999999.99, 0, 0, 0, 0, 1.0);

-- Step 2: Confirm bad row exists now
SELECT * FROM CITY_REVENUE WHERE city = 'TEST_CITY';

-- Step 3: Wait 1-2 minutes then query 5 minutes ago using Time Travel
SELECT * FROM CITY_REVENUE
    AT(OFFSET => -300)
WHERE city = 'TEST_CITY';
-- Returns 0 rows — confirms row was not present 5 minutes ago

-- Step 4: Clean up the bad row
DELETE FROM CITY_REVENUE WHERE city = 'TEST_CITY';
