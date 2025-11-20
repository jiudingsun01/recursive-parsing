WITH inpatient AS (
  -- Inpatient data (2011-2015) with cost per record
  SELECT
    provider_id,
    SAFE_CAST(_TABLE_SUFFIX AS INT64)                              AS year,
    average_medicare_payments * total_discharges                  AS cost
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_*`
  WHERE _TABLE_SUFFIX IN ('2011','2012','2013','2014','2015')
),
outpatient AS (
  -- Outpatient data (2011-2015) with cost per record
  SELECT
    provider_id,
    SAFE_CAST(_TABLE_SUFFIX AS INT64)                              AS year,
    average_total_payments * outpatient_services                  AS cost
  FROM `bigquery-public-data.cms_medicare.outpatient_charges_*`
  WHERE _TABLE_SUFFIX IN ('2011','2012','2013','2014','2015')
),
top_provider AS (
  -- Identify provider with the highest total inpatient Medicare cost over 2011-2015
  SELECT provider_id
  FROM (
    SELECT
      provider_id,
      SUM(cost) AS total_inpatient_cost
    FROM inpatient
    GROUP BY provider_id
    ORDER BY total_inpatient_cost DESC
    LIMIT 1
  )
),
yearly_inpatient AS (
  -- Yearly average inpatient cost for that provider
  SELECT
    year,
    AVG(cost) AS avg_inpatient_cost
  FROM inpatient
  WHERE provider_id = (SELECT provider_id FROM top_provider)
  GROUP BY year
),
yearly_outpatient AS (
  -- Yearly average outpatient cost for that provider
  SELECT
    year,
    AVG(cost) AS avg_outpatient_cost
  FROM outpatient
  WHERE provider_id = (SELECT provider_id FROM top_provider)
  GROUP BY year
)
-- Combine inpatient and outpatient averages by year
SELECT
  y.year,
  yi.avg_inpatient_cost,
  yo.avg_outpatient_cost
FROM
  (SELECT DISTINCT year FROM (SELECT year FROM yearly_inpatient UNION DISTINCT SELECT year FROM yearly_outpatient)) AS y
LEFT JOIN yearly_inpatient yi ON y.year = yi.year
LEFT JOIN yearly_outpatient yo ON y.year = yo.year
ORDER BY y.year;