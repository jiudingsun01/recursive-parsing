SELECT
  t2011.geo_id,
  t2011.total_pop AS total_pop_2011,
  t2011.median_income AS median_income_2011,
  t2018.total_pop AS total_pop_2018,
  t2018.median_income AS median_income_2018,
  SAFE_DIVIDE(t2018.total_pop - t2011.total_pop, t2011.total_pop) * 100 AS pct_change_pop,
  t2018.median_income - t2011.median_income AS abs_change_median_income
FROM
  `bigquery-public-data.census_bureau_acs.censustract_2011_5yr` t2011
JOIN
  `bigquery-public-data.census_bureau_acs.censustract_2018_5yr` t2018
ON
  t2011.geo_id = t2018.geo_id
WHERE
  t2011.geo_id LIKE '36047%'
  AND t2011.total_pop > 1000
  AND t2018.total_pop > 1000