-- 1) Identify the provider with the highest total inpatient Medicare cost (2011-2015)
WITH inpatient_totals AS (
  SELECT
    provider_id,
    SUM(total_discharges * average_medicare_payments) AS total_inpatient_cost
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_*`
  WHERE _TABLE_SUFFIX BETWEEN '2011' AND '2015'
  GROUP BY provider_id
),
top_provider AS (
  SELECT provider_id
  FROM inpatient_totals
  ORDER BY total_inpatient_cost DESC
  LIMIT 1
),

-- 2) Keep a single (representative) name for that provider
provider_info AS (
  SELECT
    provider_id,
    ANY_VALUE(provider_name) AS provider_name
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_*`
  WHERE _TABLE_SUFFIX BETWEEN '2011' AND '2015'
    AND provider_id IN (SELECT provider_id FROM top_provider)
  GROUP BY provider_id
),

-- 3) Yearly average inpatient cost for the selected provider
yearly_inpatient AS (
  SELECT
    CAST(SUBSTR(_TABLE_SUFFIX, -4) AS INT64) AS year,
    AVG(total_discharges * average_medicare_payments) AS avg_inpatient_cost
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_*`
  WHERE _TABLE_SUFFIX BETWEEN '2011' AND '2015'
    AND provider_id IN (SELECT provider_id FROM top_provider)
  GROUP BY year
),

-- 4) Yearly average outpatient cost for the selected provider
yearly_outpatient AS (
  SELECT
    CAST(SUBSTR(_TABLE_SUFFIX, -4) AS INT64) AS year,
    AVG(outpatient_services * average_total_payments) AS avg_outpatient_cost
  FROM `bigquery-public-data.cms_medicare.outpatient_charges_*`
  WHERE _TABLE_SUFFIX BETWEEN '2011' AND '2015'
    AND provider_id IN (SELECT provider_id FROM top_provider)
  GROUP BY year
)

-- 5) Assemble the final yearly view (2011-2015)
SELECT
  pi.provider_id,
  pi.provider_name,
  y.year,
  ROUND(iy.avg_inpatient_cost, 4)  AS avg_inpatient_cost,
  ROUND(oy.avg_outpatient_cost,4)  AS avg_outpatient_cost
FROM (SELECT 2011 AS year UNION ALL
      SELECT 2012 UNION ALL
      SELECT 2013 UNION ALL
      SELECT 2014 UNION ALL
      SELECT 2015) AS y
CROSS JOIN provider_info pi
LEFT JOIN yearly_inpatient  AS iy USING (year)
LEFT JOIN yearly_outpatient AS oy USING (year)
ORDER BY y.year;