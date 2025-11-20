WITH inpatient AS (
  SELECT
    provider_id,
    ANY_VALUE(provider_name) AS provider_name,
    SUM(average_total_payments) AS inpatient_cost
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014`
  GROUP BY provider_id
),
outpatient AS (
  SELECT
    provider_id,
    ANY_VALUE(provider_name) AS provider_name,
    SUM(average_total_payments) AS outpatient_cost
  FROM `bigquery-public-data.cms_medicare.outpatient_charges_2014`
  GROUP BY provider_id
),
combined AS (
  SELECT
    COALESCE(i.provider_id, o.provider_id) AS provider_id,
    COALESCE(i.provider_name, o.provider_name) AS provider_name,
    IFNULL(i.inpatient_cost, 0)  AS inpatient_cost,
    IFNULL(o.outpatient_cost, 0) AS outpatient_cost,
    IFNULL(i.inpatient_cost, 0) + IFNULL(o.outpatient_cost, 0) AS combined_cost
  FROM inpatient i
  FULL OUTER JOIN outpatient o
    ON i.provider_id = o.provider_id
)
SELECT
  provider_id,
  provider_name,
  inpatient_cost,
  outpatient_cost,
  combined_cost
FROM combined
ORDER BY combined_cost DESC
LIMIT 1;