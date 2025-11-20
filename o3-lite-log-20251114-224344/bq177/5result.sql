WITH inpatient AS (
  -- 2011-2015 inpatient tables
  SELECT provider_id,
         2011 AS year,
         total_discharges * average_medicare_payments AS cost
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2011`
  UNION ALL
  SELECT provider_id, 2012, total_discharges * average_medicare_payments
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2012`
  UNION ALL
  SELECT provider_id, 2013, total_discharges * average_medicare_payments
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2013`
  UNION ALL
  SELECT provider_id, 2014, total_discharges * average_medicare_payments
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014`
  UNION ALL
  SELECT provider_id, 2015, total_discharges * average_medicare_payments
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2015`
),
-- total inpatient cost per provider over 2011-2015
provider_totals AS (
  SELECT
    provider_id,
    SUM(cost) AS total_inpatient_cost
  FROM inpatient
  GROUP BY provider_id
  ORDER BY total_inpatient_cost DESC
  LIMIT 1
),
-- yearly average inpatient cost for the top provider
yearly_inpatient AS (
  SELECT
    year,
    AVG(cost) AS avg_inpatient_cost
  FROM inpatient
  WHERE provider_id = (SELECT provider_id FROM provider_totals)
  GROUP BY year
),
outpatient AS (
  -- 2011-2015 outpatient tables
  SELECT provider_id,
         2011 AS year,
         outpatient_services * average_total_payments AS cost
  FROM `bigquery-public-data.cms_medicare.outpatient_charges_2011`
  UNION ALL
  SELECT provider_id, 2012, outpatient_services * average_total_payments
  FROM `bigquery-public-data.cms_medicare.outpatient_charges_2012`
  UNION ALL
  SELECT provider_id, 2013, outpatient_services * average_total_payments
  FROM `bigquery-public-data.cms_medicare.outpatient_charges_2013`
  UNION ALL
  SELECT provider_id, 2014, outpatient_services * average_total_payments
  FROM `bigquery-public-data.cms_medicare.outpatient_charges_2014`
  UNION ALL
  SELECT provider_id, 2015, outpatient_services * average_total_payments
  FROM `bigquery-public-data.cms_medicare.outpatient_charges_2015`
),
-- yearly average outpatient cost for the top provider
yearly_outpatient AS (
  SELECT
    year,
    AVG(cost) AS avg_outpatient_cost
  FROM outpatient
  WHERE provider_id = (SELECT provider_id FROM provider_totals)
  GROUP BY year
)
-- combine inpatient and outpatient results
SELECT
  y.year,
  yi.avg_inpatient_cost,
  yo.avg_outpatient_cost
FROM (
  SELECT DISTINCT year FROM yearly_inpatient
  UNION DISTINCT
  SELECT DISTINCT year FROM yearly_outpatient
) AS y
LEFT JOIN yearly_inpatient yi USING (year)
LEFT JOIN yearly_outpatient yo USING (year)
ORDER BY year;