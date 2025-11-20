WITH base AS (
  SELECT
    drg_definition,
    provider_city AS city,
    total_discharges,
    average_total_payments
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014`
),
-- find the DRG with the greatest total discharges across all providers
max_drg AS (
  SELECT
    drg_definition
  FROM (
    SELECT
      drg_definition,
      SUM(total_discharges) AS total_drg_discharges
    FROM base
    GROUP BY drg_definition
    ORDER BY total_drg_discharges DESC
    LIMIT 1
  )
),
-- for that DRG, compute discharge counts and weighted avg total payments by city
city_metrics AS (
  SELECT
    b.city,
    SUM(b.total_discharges) AS city_discharges,
    SUM(b.total_discharges * b.average_total_payments)
    / SUM(b.total_discharges)     AS weighted_avg_total_payments
  FROM base AS b
  JOIN max_drg AS d
    ON b.drg_definition = d.drg_definition
  GROUP BY b.city
),
-- top 3 cities (by discharges) for that DRG
top_cities AS (
  SELECT *
  FROM city_metrics
  ORDER BY city_discharges DESC
  LIMIT 3
)
SELECT
  (SELECT drg_definition FROM max_drg)      AS drg_definition_with_max_discharges,
  city,
  city_discharges                          AS total_discharges_in_city,
  weighted_avg_total_payments
FROM top_cities
ORDER BY total_discharges_in_city DESC;