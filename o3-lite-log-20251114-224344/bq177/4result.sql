/* ---------------------------------------------------------------
   1.  Identify the provider whose TOTAL inpatient Medicare cost
       ( Σ average_medicare_payments × total_discharges )
       is greatest across 2011-2015.
   2.  For that provider, return for each calendar year (2011-2015):
         • average inpatient cost   = AVG(average_medicare_payments × total_discharges)
         • average outpatient cost  = AVG(average_total_payments   × outpatient_services)
-----------------------------------------------------------------*/
WITH -------------------------------------------------------------

-- 1)  All inpatient rows 2011-2015 with row-level cost
inpatient_rows AS (
  SELECT
    _TABLE_SUFFIX                     AS yr,              -- '2011', … , '2015'
    provider_id,
    provider_name,
    (average_medicare_payments * total_discharges) AS row_cost
  FROM `bigquery-public-data.cms_medicare.inpatient_charges_*`
  WHERE _TABLE_SUFFIX IN ('2011','2012','2013','2014','2015')
),

-- 2)  Aggregate to find the top-cost provider across the 5-year span
top_provider AS (
  SELECT
    provider_id,
    provider_name,
    SUM(row_cost) AS five_year_cost
  FROM inpatient_rows
  GROUP BY provider_id, provider_name
  ORDER BY five_year_cost DESC
  LIMIT 1
),

-- 3)  Yearly average inpatient cost for that provider
yearly_inpatient AS (
  SELECT
    yr AS year,
    AVG(row_cost) AS avg_inpatient_cost
  FROM inpatient_rows
  WHERE provider_id = (SELECT provider_id FROM top_provider)
  GROUP BY yr
),

-- 4)  Yearly average outpatient cost for that provider
yearly_outpatient AS (
  SELECT
    _TABLE_SUFFIX                                        AS year,
    AVG(average_total_payments * outpatient_services)    AS avg_outpatient_cost
  FROM `bigquery-public-data.cms_medicare.outpatient_charges_*`
  WHERE _TABLE_SUFFIX IN ('2011','2012','2013','2014','2015')
    AND provider_id = (SELECT provider_id FROM top_provider)
  GROUP BY year
)

-- 5)  Combine and present results
SELECT
  yi.year,
  yi.avg_inpatient_cost,
  yo.avg_outpatient_cost
FROM yearly_inpatient  yi
LEFT JOIN yearly_outpatient yo
       USING (year)
ORDER BY yi.year;