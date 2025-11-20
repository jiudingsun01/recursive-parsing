WITH us_daily AS (
  SELECT
    `date`,
    cumulative_confirmed
  FROM `bigquery-public-data.covid19_open_data.covid19_open_data`
  WHERE
    location_key = 'US'                -- country-level United States
    AND aggregation_level = 0          -- nationwide aggregation
    AND `date` BETWEEN '2020-03-01' AND '2020-04-30'   -- March & April 2020
),
with_prev AS (
  SELECT
    `date`,
    cumulative_confirmed,
    LAG(cumulative_confirmed) OVER (ORDER BY `date`) AS prev_cumulative
  FROM us_daily
),
growth_rates AS (
  SELECT
    `date`,
    SAFE_DIVIDE(cumulative_confirmed - prev_cumulative, prev_cumulative) AS growth_rate
  FROM with_prev
  WHERE prev_cumulative IS NOT NULL          -- exclude first row (no previous day)
)
SELECT
  FORMAT_DATE('%m-%d', `date`) AS highest_growth_day
FROM growth_rates
ORDER BY growth_rate DESC
LIMIT 1;