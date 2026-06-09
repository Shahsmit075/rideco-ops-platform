SELECT
  pickup_city,
  vehicle_type,
  COUNT(*)                                                       AS total_trips,
  COUNTIF(payment_method = 'Cash')                               AS cash_trips,
  ROUND(COUNTIF(payment_method = 'Cash') * 100.0 / COUNT(*), 2) AS cash_pct,
  COUNTIF(payment_method = 'Card')                               AS card_trips,
  COUNTIF(payment_method = 'Wallet')                             AS wallet_trips,
  COUNTIF(payment_method = 'Corporate')                          AS corporate_trips
FROM `ride-platform-492808.rideco_analytics.trips`
WHERE status = 'Completed'
GROUP BY pickup_city, vehicle_type
HAVING cash_pct > 30
ORDER BY cash_pct DESC;