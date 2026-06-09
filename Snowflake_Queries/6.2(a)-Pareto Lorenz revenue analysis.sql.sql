USE DATABASE RIDECO;
USE SCHEMA OPS;
USE WAREHOUSE RIDECO_WH;

WITH driver_revenue AS (
    SELECT
        driver_id,
        SUM(total_earnings) AS total_earnings
    FROM DRIVER_KPIS
    GROUP BY driver_id
    ORDER BY total_earnings DESC
),
cumulative AS (
    SELECT
        driver_id,
        total_earnings,
        SUM(total_earnings) OVER (ORDER BY total_earnings DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS cumulative_earnings,
        SUM(total_earnings) OVER () AS grand_total,
        ROW_NUMBER() OVER (ORDER BY total_earnings DESC) AS driver_rank,
        COUNT(*) OVER () AS total_drivers
    FROM driver_revenue
)
SELECT
    driver_rank,
    total_drivers,
    driver_id,
    ROUND(total_earnings, 2)                              AS total_earnings,
    ROUND(cumulative_earnings, 2)                         AS cumulative_earnings,
    ROUND(cumulative_earnings / grand_total * 100, 2)     AS cumulative_pct,
    ROUND(driver_rank / total_drivers * 100, 2)           AS pct_of_drivers
FROM cumulative
WHERE cumulative_earnings / grand_total <= 0.80
   OR (cumulative_earnings - total_earnings) / grand_total < 0.80
ORDER BY driver_rank
LIMIT 20;