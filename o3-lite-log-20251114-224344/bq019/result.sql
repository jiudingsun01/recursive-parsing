WITH drg_totals AS (
  -- 1.  Compute total discharges for every DRG definition
  SELECT
    drg_definition,
    SUM(total_discharges) AS total_discharges
  FROM
    `bigquery-public-data.cms_medicare.inpatient_charges_2014`
  GROUP BY
    drg_definition
),
target_drg AS (
  -- 2.  Pick the DRG definition with the highest overall discharges
  SELECT
    drg_definition
  FROM
    drg_totals
  ORDER BY
    total_discharges DESC
  LIMIT 1
),
city_level AS (
  -- 3.  For that DRG, aggregate discharges and build a weighted
  --     average of total payments by city
  SELECT
    ic.provider_city AS city,
    SUM(ic.total_discharges)                          AS city_discharges,
    SUM(ic.average_total_payments * ic.total_discharges)
      / SUM(ic.total_discharges)                      AS weighted_avg_total_payments
  FROM
    `bigquery-public-data.cms_medicare.inpatient_charges_2014` AS ic
  JOIN
    target_drg td
  ON
    ic.drg_definition = td.drg_definition
  GROUP BY
    city
),
top_three_cities AS (
  -- 4.  Take the three cities with the most discharges
  SELECT
    city,
    city_discharges,
    weighted_avg_total_payments
  FROM
    city_level
  ORDER BY
    city_discharges DESC
  LIMIT 3
)
-- 5.  Return required result
SELECT
  city,
  weighted_avg_total_payments
FROM
  top_three_cities
ORDER BY
  city_discharges DESC;