SELECT 
  pop.country_name,
  covid.confirmed AS confirmed_cases,
  pop.total_population,
  SAFE_DIVIDE(covid.confirmed, pop.total_population) * 100000 AS cases_per_100k
FROM (
  SELECT 
    country_region,
    SUM(confirmed) AS confirmed
  FROM `bigquery-public-data.covid19_jhu_csse.summary`
  WHERE date = DATE('2020-04-20')
  GROUP BY country_region
) covid
JOIN `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_001744_c79d54d3` pop
  ON covid.country_region = pop.country_name