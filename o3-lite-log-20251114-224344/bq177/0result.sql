-- 1) Find the provider with the largest TOTAL inpatient Medicare cost
--    across 2011-2015 (sum of average_medicare_payments * total_discharges)
-- 2) For that provider, compute for each year (2011-2015):
--        a) Yearly average INPATIENT cost   = AVG(average_medicare_payments * total_discharges)
--        b) Yearly average OUTPATIENT cost = AVG(average_total_payments   * outpatient_services)
-- 3) Return the year-by-year results

WITH
/* -------- Inpatient 2011-2015, row-level cost -------- */
inpatient AS (
  SELECT 2011 AS yr, provider_id, provider_name,
         average_medicare_payments * total_discharges AS cost
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2011`
  UNION ALL
  SELECT 2012, provider_id, provider_name,
         average_medicare_payments * total_discharges
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2012`
  UNION ALL
  SELECT 2013, provider_id, provider_name,
         average_medicare_payments * total_discharges
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2013`
  UNION ALL
  SELECT 2014, provider_id, provider_name,
         average_medicare_payments * total_discharges
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014`
  UNION ALL
  SELECT 2015, provider_id, provider_name,
         average_medicare_payments * total_discharges
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2015`
),
/* -------- Total inpatient cost per provider (all 5 yrs) -------- */
total_inpatient AS (
  SELECT
    provider_id,
    ANY_VALUE(provider_name) AS provider_name,
    SUM(cost) AS total_inpatient_cost
  FROM inpatient
  GROUP BY provider_id
),
/* -------- Provider with the highest cumulative inpatient cost -------- */
top_provider AS (
  SELECT provider_id, provider_name
  FROM total_inpatient
  ORDER BY total_inpatient_cost DESC
  LIMIT 1
),
/* -------- Yearly average inpatient cost for that provider -------- */
inpatient_yearly AS (
  SELECT
    i.yr AS year,
    AVG(i.cost) AS yearly_avg_inpatient_cost
  FROM inpatient i
  JOIN top_provider tp
    ON i.provider_id = tp.provider_id
  GROUP BY i.yr
),
/* -------- Outpatient 2011-2015, row-level cost -------- */
outpatient AS (
  SELECT 2011 AS yr, provider_id,
         average_total_payments * outpatient_services AS cost
  FROM `bigquery-public-data.cms_medicare.outpatient_charges_2011`
  UNION ALL
  SELECT 2012, provider_id,
         average_total_payments * outpatient_services
  FROM `bigquery-public-data.cms_medicare.outpatient_charges_2012`
  UNION ALL
  SELECT 2013, provider_id,
         average_total_payments * outpatient_services
  FROM `bigquery-public-data.cms_medicare.outpatient_charges_2013`
  UNION ALL
  SELECT 2014, provider_id,
         average_total_payments * outpatient_services
  FROM `bigquery-public-data.cms_medicare.outpatient_charges_2014`
  UNION ALL
  SELECT 2015, provider_id,
         average_total_payments * outpatient_services
  FROM `bigquery-public-data.cms_medicare.outpatient_charges_2015`
),
/* -------- Yearly average outpatient cost for that provider -------- */
outpatient_yearly AS (
  SELECT
    o.yr AS year,
    AVG(o.cost) AS yearly_avg_outpatient_cost
  FROM outpatient o
  JOIN top_provider tp
    ON o.provider_id = tp.provider_id
  GROUP BY o.yr
)
/* -------- Final year-by-year summary -------- */
SELECT
  tp.provider_id,
  tp.provider_name,
  y.year,
  iy.yearly_avg_inpatient_cost,
  oy.yearly_avg_outpatient_cost
FROM top_provider tp
CROSS JOIN UNNEST([STRUCT(2011 AS year),
                   STRUCT(2012 AS year),
                   STRUCT(2013 AS year),
                   STRUCT(2014 AS year),
                   STRUCT(2015 AS year)]) AS y
LEFT JOIN inpatient_yearly  iy ON iy.year = y.year
LEFT JOIN outpatient_yearly oy ON oy.year = y.year
ORDER BY y.year;