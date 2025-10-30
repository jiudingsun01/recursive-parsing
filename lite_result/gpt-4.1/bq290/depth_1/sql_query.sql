WITH daily_stats AS (
  SELECT
    date,
    country,
    MAX(`max`) AS max_temp,
    MIN(`min`) AS min_temp,
    AVG(`temp`) AS avg_temp
  FROM `revursing-parsing.temp_recursive_parser.multitable_subquery_depth_0_20251030_000219_1be799b4`
  WHERE date BETWEEN '2023-10-01' AND '2023-10-31'
    AND country IN ('US', 'UK')
  GROUP BY date, country
),
pivoted AS (
  SELECT
    date,
    MAX(IF(country = 'US', max_temp, NULL)) AS us_max,
    MAX(IF(country = 'UK', max_temp, NULL)) AS uk_max,
    MAX(IF(country = 'US', min_temp, NULL)) AS us_min,
    MAX(IF(country = 'UK', min_temp, NULL)) AS uk_min,
    MAX(IF(country = 'US', avg_temp, NULL)) AS us_avg,
    MAX(IF(country = 'UK', avg_temp, NULL)) AS uk_avg
  FROM daily_stats
  GROUP BY date
)
SELECT
  date,
  us_max - uk_max AS diff_max_temp,
  us_min - uk_min AS diff_min_temp,
  us_avg - uk_avg AS diff_avg_temp
FROM pivoted
ORDER BY date;