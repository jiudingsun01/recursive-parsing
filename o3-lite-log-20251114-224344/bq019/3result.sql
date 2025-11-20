WITH base AS (
  SELECT
    drg_definition,
    provider_city,
    total_discharges,
    average_total_payments
  FROM
    `bigquery-public-data.cms_medicare.inpatient_charges_2014`
),

-- 1. Find the DRG definition with the highest total discharges in 2014
top_drg AS (
  SELECT
    drg_definition
  FROM (
    SELECT
      drg_definition,
      SUM(total_discharges) AS total_discharges
    FROM
      base
    GROUP BY
      drg_definition
    ORDER BY
      total_discharges DESC
    LIMIT 1
  )
),

-- 2. Within that DRG, find the three cities with the most discharges
top_cities AS (
  SELECT
    provider_city,
    SUM(total_discharges) AS city_discharges
  FROM
    base
  WHERE
    drg_definition = (SELECT drg_definition FROM top_drg)
  GROUP BY
    provider_city
  ORDER BY
    city_discharges DESC
  LIMIT 3
)

-- 3. For those cities, calculate the weighted average total payments
SELECT
  tc.provider_city AS city,
  SUM(b.average_total_payments * b.total_discharges)
/ SUM(b.total_discharges) AS weighted_avg_total_payments
FROM
  base AS b
JOIN
  top_drg td
ON
  b.drg_definition = td.drg_definition
JOIN
  top_cities tc
ON
  b.provider_city = tc.provider_city
GROUP BY
  city
ORDER BY
  SUM(b.total_discharges) DESC;