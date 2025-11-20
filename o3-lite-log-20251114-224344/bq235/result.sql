-- Find the provider with the highest combined average cost (inpatient + outpatient) in 2014
WITH inpatient AS (
  SELECT
    provider_id,
    ANY_VALUE(provider_name)            AS provider_name,
    AVG(average_total_payments)         AS avg_inpatient_cost
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014`
  GROUP BY provider_id
),
outpatient AS (
  SELECT
    provider_id,
    ANY_VALUE(provider_name)            AS provider_name,
    AVG(average_total_payments)         AS avg_outpatient_cost
  FROM `bigquery-public-data.cms_medicare.outpatient_charges_2014`
  GROUP BY provider_id
),
combined AS (
  SELECT
    COALESCE(i.provider_id, o.provider_id)                         AS provider_id,
    COALESCE(i.provider_name, o.provider_name)                     AS provider_name,
    IFNULL(i.avg_inpatient_cost, 0)                                AS avg_inpatient_cost,
    IFNULL(o.avg_outpatient_cost, 0)                               AS avg_outpatient_cost,
    IFNULL(i.avg_inpatient_cost, 0) + IFNULL(o.avg_outpatient_cost, 0) AS combined_avg_cost
  FROM inpatient AS i
  FULL OUTER JOIN outpatient AS o
  ON i.provider_id = o.provider_id
)
SELECT
  provider_id,
  provider_name,
  avg_inpatient_cost,
  avg_outpatient_cost,
  combined_avg_cost
FROM combined
ORDER BY combined_avg_cost DESC
LIMIT 1;