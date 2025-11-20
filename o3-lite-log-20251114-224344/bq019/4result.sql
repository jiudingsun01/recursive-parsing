WITH drg_max AS (
  -- 1. Find the DRG definition with the greatest overall number of discharges
  SELECT
    drg_definition,
    SUM(total_discharges) AS total_discharges
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014`
  GROUP BY drg_definition
  ORDER BY total_discharges DESC
  LIMIT 1
),
drg_rows AS (
  -- 2. Keep only rows for that DRG definition
  SELECT ic.*
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014` ic
  JOIN drg_max dm
  ON ic.drg_definition = dm.drg_definition
),
city_metrics AS (
  -- 3. Aggregate by city: total discharges and weighted-average total payments
  SELECT
    provider_city AS city,
    SUM(total_discharges)                                    AS city_total_discharges,
    SUM(total_discharges * average_total_payments)
      / SUM(total_discharges)                                AS weighted_avg_total_payments
  FROM drg_rows
  GROUP BY city
),
top3_cities AS (
  -- 4. Pick the three cities with the most discharges for that DRG
  SELECT *
  FROM city_metrics
  ORDER BY city_total_discharges DESC
  LIMIT 3
)
-- 5. Final output
SELECT
  (SELECT drg_definition FROM drg_max)        AS drg_definition_with_max_discharges,
  city,
  city_total_discharges,
  ROUND(weighted_avg_total_payments, 4)       AS weighted_avg_total_payments
FROM top3_cities
ORDER BY city_total_discharges DESC;