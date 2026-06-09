WITH monthly_freq AS (
  SELECT
    pickup_city                                      AS city,
    DATE_TRUNC(DATE(trip_start_time), MONTH)         AS trip_month,
    COUNT(*)                                         AS total_trips,
    COUNT(DISTINCT rider_id)                         AS active_riders,
    ROUND(COUNT(*) / COUNT(DISTINCT rider_id), 2)    AS trips_per_rider
  FROM `ride-platform-492808.rideco_analytics.trips`
  WHERE status = 'Completed'
  GROUP BY city, trip_month
),
with_lag AS (
  SELECT *,
    LAG(trips_per_rider) OVER (
      PARTITION BY city ORDER BY trip_month
    ) AS prev_freq
  FROM monthly_freq
),
declining AS (
  SELECT *,
    CASE WHEN trips_per_rider < prev_freq THEN 1 ELSE 0 END AS is_decline
  FROM with_lag
),
consecutive AS (
  SELECT city, trip_month, trips_per_rider, prev_freq,
    SUM(is_decline) OVER (
      PARTITION BY city ORDER BY trip_month
      ROWS BETWEEN 1 PRECEDING AND CURRENT ROW
    ) AS consec_declines
  FROM declining
)
SELECT city, trip_month, trips_per_rider, prev_freq, consec_declines
FROM consecutive
WHERE consec_declines >= 2
ORDER BY city, trip_month;