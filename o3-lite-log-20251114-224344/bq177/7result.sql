/*--------------------------------------------------------------
  1) Identify the hospital provider whose TOTAL inpatient
     Medicare cost (Σ avg_medicare_payments * total_discharges)
     is greatest over 2011-2015.

  2) For that provider, return for each year (2011-2015):
         • average inpatient cost
         • average outpatient cost
     where
         inpatient  cost per record  = avg_medicare_payments * total_discharges
         outpatient cost per record = avg_total_payments   * outpatient_services
     and the “average … cost” is the mean of the per-record costs
     for that provider in that year.
----------------------------------------------------------------*/
WITH inpatient AS (
  SELECT
    -- suffix is 1-5 (because pattern ends in 201*)
    2010 + CAST(_TABLE_SUFFIX AS INT64)     AS year,
    provider_id                             AS provider_id,
    (CAST(average_medicare_payments AS FLOAT64)
     * CAST(total_discharges       AS FLOAT64)) AS record_cost
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_201*`
  WHERE _TABLE_SUFFIX IN ('1','2','3','4','5')   -- 2011-2015
),
inpatient_totals AS (
  SELECT
    provider_id,
    SUM(record_cost) AS total_inpatient_cost
  FROM inpatient
  GROUP BY provider_id
),
top_provider AS (
  SELECT provider_id
  FROM inpatient_totals
  ORDER BY total_inpatient_cost DESC
  LIMIT 1
),
inpatient_yearly AS (
  SELECT
    year,
    AVG(record_cost) AS avg_inpatient_cost
  FROM inpatient
  WHERE provider_id = (SELECT provider_id FROM top_provider)
  GROUP BY year
),
outpatient AS (
  SELECT
    2010 + CAST(_TABLE_SUFFIX AS INT64)                 AS year,
    provider_id                                         AS provider_id,
    (CAST(average_total_payments AS FLOAT64)
     * CAST(outpatient_services    AS FLOAT64))         AS record_cost
  FROM `bigquery-public-data.cms_medicare.outpatient_charges_201*`
  WHERE _TABLE_SUFFIX IN ('1','2','3','4','5')          -- 2011-2015
),
outpatient_yearly AS (
  SELECT
    year,
    AVG(record_cost) AS avg_outpatient_cost
  FROM outpatient
  WHERE provider_id = (SELECT provider_id FROM top_provider)
  GROUP BY year
),
years AS (
  SELECT 2011 AS year UNION ALL
  SELECT 2012 UNION ALL
  SELECT 2013 UNION ALL
  SELECT 2014 UNION ALL
  SELECT 2015
)
SELECT
  y.year,
  tp.provider_id,
  iy.avg_inpatient_cost,
  oy.avg_outpatient_cost
FROM years y
CROSS JOIN top_provider tp
LEFT JOIN inpatient_yearly  iy ON y.year = iy.year
LEFT JOIN outpatient_yearly oy ON y.year = oy.year
ORDER BY y.year;