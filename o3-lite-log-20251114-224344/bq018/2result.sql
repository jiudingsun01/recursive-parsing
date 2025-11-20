SELECT
  FORMAT_DATE('%m-%d', date) AS day_with_highest_growth
FROM (
  SELECT
    date,
    new_confirmed,
    LAG(cumulative_confirmed) OVER (ORDER BY date) AS prev_cumulative,
    SAFE_DIVIDE(new_confirmed,
                LAG(cumulative_confirmed) OVER (ORDER BY date)) AS growth_rate
  FROM `bigquery-public-data.covid19_open_data.covid19_open_data`
  WHERE
    country_code = 'US'
    AND aggregation_level = 0
    AND date BETWEEN '2020-03-01' AND '2020-04-30'
)
WHERE prev_cumulative IS NOT NULL
ORDER BY growth_rate DESC
LIMIT 1;