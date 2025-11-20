WITH us_daily AS (
  SELECT
    `date`,
    `new_confirmed`,
    `cumulative_confirmed`,
    LAG(`cumulative_confirmed`) OVER (ORDER BY `date`) AS prev_cumulative
  FROM `bigquery-public-data.covid19_open_data.covid19_open_data`
  WHERE
    `location_key` = 'US'          -- national‐level data
    AND `date` BETWEEN '2020-03-01' AND '2020-04-30'
),
growth AS (
  SELECT
    `date`,
    SAFE_DIVIDE(`new_confirmed`, prev_cumulative) AS growth_rate   -- daily % growth
  FROM us_daily
)
SELECT
  FORMAT_DATE('%m-%d', `date`) AS `day`
FROM growth
ORDER BY growth_rate DESC
LIMIT 1;