SELECT
  c.county_name,
  t.percentage_increase
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_2_20251030_012945_c7fd4ac3` t
JOIN `bigquery-public-data.geo_us_boundaries.counties` c
  ON t.area_fips = c.county_fips_code
WHERE t.percentage_increase IS NOT NULL
ORDER BY t.percentage_increase DESC
LIMIT 1