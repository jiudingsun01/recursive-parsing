-- 1) Identify the DRG definition with the largest number of total discharges in 2014
-- 2) For that DRG, find the three cities with the most discharges
-- 3) Compute the weighted-average total payments for each of those cities 
--    (weight = total discharges for each provider row)

WITH drg_totals AS (
  SELECT
    drg_definition,
    SUM(total_discharges) AS drg_total_discharges
  FROM
    `bigquery-public-data.cms_medicare.inpatient_charges_2014`
  GROUP BY
    drg_definition
),
top_drg AS (
  SELECT
    drg_definition
  FROM
    drg_totals
  ORDER BY
    drg_total_discharges DESC
  LIMIT 1
),
drg_city_detail AS (
  SELECT
    ic.provider_city    AS city,
    ic.total_discharges,
    ic.average_total_payments
  FROM
    `bigquery-public-data.cms_medicare.inpatient_charges_2014` AS ic
    JOIN top_drg td
      ON ic.drg_definition = td.drg_definition
),
city_aggregates AS (
  SELECT
    city,
    SUM(total_discharges)                                             AS city_total_discharges,
    SUM(average_total_payments * total_discharges)
      / SUM(total_discharges)                                         AS weighted_avg_total_payments
  FROM
    drg_city_detail
  GROUP BY
    city
)
SELECT
  city,
  weighted_avg_total_payments
FROM
  city_aggregates
ORDER BY
  city_total_discharges DESC
LIMIT 3;