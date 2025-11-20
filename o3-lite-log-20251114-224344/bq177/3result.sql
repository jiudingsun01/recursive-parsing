/* -----------------------------------------------------------
   Year-by-year inpatient & outpatient averages for the provider
   with the highest total inpatient Medicare cost (2011-2015)
------------------------------------------------------------*/
WITH inpatient_union AS (
  /* combine all five inpatient charge tables */
  SELECT 2011 AS year, provider_id, provider_name,
         average_medicare_payments * total_discharges AS cost_impact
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
provider_totals AS (
  /* sum 2011-2015 inpatient cost per provider */
  SELECT
    provider_id,
    ANY_VALUE(provider_name) AS provider_name,
    SUM(cost_impact)         AS total_inpatient_cost
  FROM inpatient_union
  GROUP BY provider_id
),
top_provider AS (
  /* provider with the greatest total inpatient cost */
  SELECT provider_id, provider_name
  FROM   provider_totals
  ORDER  BY total_inpatient_cost DESC
  LIMIT  1
),
yearly_inpatient AS (
  /* average inpatient cost per year for the top provider */
  SELECT
    year,
    AVG(cost_impact) AS avg_inpatient_cost
  FROM   inpatient_union
  WHERE  provider_id = (SELECT provider_id FROM top_provider)
  GROUP  BY year
),
outpatient_union AS (
  /* combine all five outpatient charge tables */
  SELECT 2011 AS year, provider_id,
         average_total_payments * outpatient_services AS cost_impact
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
yearly_outpatient AS (
  /* average outpatient cost per year for the top provider */
  SELECT
    year,
    AVG(cost_impact) AS avg_outpatient_cost
  FROM   outpatient_union
  WHERE  provider_id = (SELECT provider_id FROM top_provider)
  GROUP  BY year
),
years AS (
  /* helper table with the five calendar years */
  SELECT 2011 AS year UNION ALL
  SELECT 2012 UNION ALL
  SELECT 2013 UNION ALL
  SELECT 2014 UNION ALL
  SELECT 2015
)
-- final presentation
SELECT
  tp.provider_id,
  tp.provider_name,
  y.year,
  IFNULL(i.avg_inpatient_cost, 0)  AS avg_inpatient_cost,
  IFNULL(o.avg_outpatient_cost, 0) AS avg_outpatient_cost
FROM        top_provider tp
CROSS JOIN  years            AS y
LEFT JOIN   yearly_inpatient  i ON i.year = y.year
LEFT JOIN   yearly_outpatient o ON o.year = y.year
ORDER BY    y.year;