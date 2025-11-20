WITH base AS (
  SELECT
    `drg_definition`,
    `provider_city` AS city,
    `total_discharges`,
    `average_total_payments`
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014`
),
/* 1. Find the DRG definition with the highest total discharges */
drg_totals AS (
  SELECT
    drg_definition,
    SUM(total_discharges) AS total_discharges_all
  FROM base
  GROUP BY drg_definition
  ORDER BY total_discharges_all DESC
  LIMIT 1
),
/* 2. Compute city-level stats for that DRG definition */
city_stats AS (
  SELECT
    b.provider_city AS city,
    SUM(b.total_discharges) AS city_total_discharges,
    SUM(b.average_total_payments * b.total_discharges) /
    SUM(b.total_discharges)  AS weighted_avg_total_payments
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014` b
  JOIN drg_totals d
    ON b.drg_definition = d.drg_definition
  GROUP BY city
),
/* 3. Take the top three cities by total discharges */
top_three_cities AS (
  SELECT *
  FROM city_stats
  ORDER BY city_total_discharges DESC
  LIMIT 3
)
SELECT
  (SELECT drg_definition FROM drg_totals) AS drg_definition,
  city,
  city_total_discharges,
  weighted_avg_total_payments
FROM top_three_cities
ORDER BY city_total_discharges DESC;