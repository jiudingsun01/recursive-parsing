-- Yearly average inpatient and outpatient costs (2011-2015) for the provider
-- with the highest total inpatient Medicare cost over that period.
WITH
-- 1.  Gather all inpatient rows 2011-2015 with their year
inpatient_union AS (
  SELECT 2011 AS yr, provider_id,
         average_medicare_payments * total_discharges AS ip_cost
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2011`
  UNION ALL
  SELECT 2012, provider_id,
         average_medicare_payments * total_discharges
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2012`
  UNION ALL
  SELECT 2013, provider_id,
         average_medicare_payments * total_discharges
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2013`
  UNION ALL
  SELECT 2014, provider_id,
         average_medicare_payments * total_discharges
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014`
  UNION ALL
  SELECT 2015, provider_id,
         average_medicare_payments * total_discharges
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_2015`
),

-- 2.  Identify the provider with the largest 5-year total inpatient cost
top_inpatient_provider AS (
  SELECT provider_id
  FROM (
    SELECT
      provider_id,
      SUM(ip_cost) AS five_year_inpatient_total
    FROM inpatient_union
    GROUP BY provider_id
    ORDER BY five_year_inpatient_total DESC
    LIMIT 1
  )
),

-- 3.  Yearly average inpatient cost for that provider
yearly_inpatient AS (
  SELECT
    iu.yr AS year,
    AVG(iu.ip_cost) AS avg_inpatient_cost
  FROM inpatient_union AS iu
  JOIN top_inpatient_provider tip
    ON iu.provider_id = tip.provider_id
  GROUP BY year
),

-- 4.  Gather all outpatient rows 2011-2015 with their year
outpatient_union AS (
  SELECT 2011 AS yr, provider_id,
         average_total_payments * outpatient_services AS op_cost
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

-- 5.  Yearly average outpatient cost for that provider
yearly_outpatient AS (
  SELECT
    ou.yr AS year,
    AVG(ou.op_cost) AS avg_outpatient_cost
  FROM outpatient_union AS ou
  JOIN top_inpatient_provider tip
    ON ou.provider_id = tip.provider_id
  GROUP BY year
)

-- 6.  Combine inpatient and outpatient averages per year
SELECT
  y.year,
  yi.avg_inpatient_cost,
  yo.avg_outpatient_cost
FROM
  (SELECT DISTINCT yr AS year FROM inpatient_union WHERE provider_id = (SELECT provider_id FROM top_inpatient_provider)) y
LEFT JOIN yearly_inpatient yi USING (year)
LEFT JOIN yearly_outpatient yo USING (year)
ORDER BY year;