WITH first_trips AS (
  SELECT
    rider_id,
    DATE_TRUNC(MIN(DATE(trip_start_time)), MONTH) AS cohort_month
  FROM `ride-platform-492808.rideco_analytics.trips`
  WHERE status = 'Completed'
  GROUP BY rider_id
),
rider_activity AS (
  SELECT
    rider_id,
    DATE_TRUNC(DATE(trip_start_time), MONTH) AS activity_month
  FROM `ride-platform-492808.rideco_analytics.trips`
  WHERE status = 'Completed'
  GROUP BY rider_id, activity_month
)
SELECT
  f.cohort_month,
  r.activity_month,
  DATE_DIFF(r.activity_month, f.cohort_month, MONTH) AS months_since_first_trip,
  COUNT(DISTINCT f.rider_id)                          AS cohort_size,
  COUNT(DISTINCT r.rider_id)                          AS retained_riders,
  ROUND(COUNT(DISTINCT r.rider_id) * 100.0
        / COUNT(DISTINCT f.rider_id), 2)              AS retention_pct
FROM first_trips f
LEFT JOIN rider_activity r
  ON f.rider_id = r.rider_id
  AND r.activity_month >= f.cohort_month
GROUP BY 1, 2, 3
ORDER BY cohort_month, months_since_first_trip;