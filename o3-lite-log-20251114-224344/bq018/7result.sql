WITH us_daily AS (
  SELECT
    date,
    new_confirmed,
    cumulative_confirmed,
    LAG(cumulative_confirmed) OVER (ORDER BY date) AS prev_cumulative_confirmed
  FROM `bigquery-public-data.covid19_open_data.covid19_open_data`
  WHERE country_code = 'US' 
    AND aggregation_level = 0            -- national level
),
growth_rates AS (
  SELECT
    date,
    SAFE_DIVIDE(new_confirmed, prev_cumulative_confirmed) AS growth_rate
  FROM us_daily
  WHERE prev_cumulative_confirmed IS NOT NULL
    AND prev_cumulative_confirmed > 0
    AND EXTRACT(MONTH FROM date) IN (3, 4)  -- March and April
)
SELECT 
  FORMAT_DATE('%m-%d', date) AS `MM-DD`
FROM growth_rates
ORDER BY growth_rate DESC, date
LIMIT 1;