WITH drg_totals AS (
  -- 1.  Total discharges for every DRG definition
  SELECT
    drg_definition,
    SUM(total_discharges) AS total_discharges
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014`
  GROUP BY drg_definition
),
top_drg AS (
  -- 2.  DRG definition with the highest number of discharges
  SELECT
    drg_definition
  FROM drg_totals
  ORDER BY total_discharges DESC
  LIMIT 1
),
drg_city_data AS (
  -- 3.  All rows for that DRG definition
  SELECT
    provider_city AS city,
    total_discharges,
    average_total_payments
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014`
  WHERE drg_definition = (SELECT drg_definition FROM top_drg)
),
city_aggregates AS (
  -- 4.  Discharges and weighted‐payment numerators for each city
  SELECT
    city,
    SUM(total_discharges)                                  AS city_total_discharges,
    SUM(average_total_payments * total_discharges)         AS weighted_payment_sum
  FROM drg_city_data
  GROUP BY city
),
ranked_cities AS (
  -- 5.  Rank cities by total discharges
  SELECT
    city,
    city_total_discharges,
    weighted_payment_sum,
    RANK() OVER (ORDER BY city_total_discharges DESC) AS rnk
  FROM city_aggregates
)
-- 6.  Return the top-3 cities with their weighted average total payments
SELECT
  city,
  weighted_payment_sum / city_total_discharges AS weighted_average_total_payments
FROM ranked_cities
WHERE rnk <= 3
ORDER BY city_total_discharges DESC;