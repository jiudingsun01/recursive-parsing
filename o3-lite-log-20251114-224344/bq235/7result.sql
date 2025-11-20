WITH inpatient_2014 AS (
  SELECT
    provider_id,
    ANY_VALUE(provider_name) AS provider_name,
    AVG(average_total_payments) AS avg_inpatient_cost  -- average across all DRGs
  FROM
    `bigquery-public-data.cms_medicare.inpatient_charges_2014`
  GROUP BY
    provider_id
),
outpatient_2014 AS (
  SELECT
    provider_id,
    ANY_VALUE(provider_name) AS provider_name,
    AVG(average_total_payments) AS avg_outpatient_cost  -- average across all APCs
  FROM
    `bigquery-public-data.cms_medicare.outpatient_charges_2014`
  GROUP BY
    provider_id
),
combined_costs AS (
  SELECT
    i.provider_id,
    COALESCE(i.provider_name, o.provider_name) AS provider_name,
    i.avg_inpatient_cost,
    o.avg_outpatient_cost,
    (i.avg_inpatient_cost + o.avg_outpatient_cost) AS combined_avg_cost
  FROM
    inpatient_2014 AS i
  JOIN
    outpatient_2014 AS o
  ON
    i.provider_id = o.provider_id          -- only providers present in BOTH datasets
)
SELECT
  provider_id,
  provider_name,
  avg_inpatient_cost,
  avg_outpatient_cost,
  combined_avg_cost
FROM
  combined_costs
ORDER BY
  combined_avg_cost DESC
LIMIT 1;