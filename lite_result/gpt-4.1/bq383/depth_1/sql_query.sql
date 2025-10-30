SELECT
  EXTRACT(YEAR FROM date) AS year,
  MAX(CASE WHEN element = 'PRCP' THEN value / 10 END) AS max_precipitation_mm,
  MIN(CASE WHEN element = 'TMIN' THEN value / 10 END) AS min_temperature_c,
  MAX(CASE WHEN element = 'TMAX' THEN value / 10 END) AS max_temperature_c
FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_000553_8714d1ac`
WHERE date >= DATE_SUB((SELECT MAX(date) FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_000553_8714d1ac`), INTERVAL 14 DAY)
GROUP BY year
ORDER BY year