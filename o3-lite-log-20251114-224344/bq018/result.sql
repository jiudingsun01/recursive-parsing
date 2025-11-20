WITH us_daily AS (
  SELECT
    `date`,
    new_confirmed,
    cumulative_confirmed,
    LAG(cumulative_confirmed) OVER (ORDER BY `date`) AS prev_cum
  FROM `bigquery-public-data.covid19_open_data.covid19_open_data`
  WHERE
    country_code = 'US'
    AND aggregation_level = 0            -- national level
    AND `date` BETWEEN '2020-03-01' AND '2020-04-30'
),
growth AS (
  SELECT
    `date`,
    new_confirmed,
    SAFE_DIVIDE(new_confirmed, prev_cum) AS growth_rate
  FROM us_daily
  WHERE prev_cum IS NOT NULL AND prev_cum > 0
)
SELECT
  FORMAT_DATE('%m-%d', `date`) AS highest_growth_day
FROM growth
ORDER BY growth_rate DESC
LIMIT 1;