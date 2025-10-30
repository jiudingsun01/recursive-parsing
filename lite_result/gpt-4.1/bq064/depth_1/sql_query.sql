SELECT
  t1.zip_code,
  SUM(t1.allocated_population) AS total_allocated_population,
  SUM(t1.allocated_income) AS total_allocated_income,
  ROUND(SUM(t1.allocated_income) / NULLIF(SUM(t1.allocated_population), 0), 1) AS avg_individual_income
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_012001_0d091545` t1
JOIN `bigquery-public-data.geo_us_boundaries.zip_codes` t2
  ON t1.zip_code = t2.zip_code
WHERE
  ST_DISTANCE(
    t1.zip_internal_representative_point,
    ST_GEOGPOINT(-122.191667, 47.685833)
  ) <= 8046.72
GROUP BY t1.zip_code
ORDER BY avg_individual_income DESC