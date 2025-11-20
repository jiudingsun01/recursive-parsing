WITH us_daily AS (
  SELECT
    date,
    new_confirmed,
    cumulative_confirmed,
    SAFE_DIVIDE(new_confirmed, NULLIF(cumulative_confirmed - new_confirmed, 0)) AS growth_rate
  FROM
    `bigquery-public-data.covid19_open_data.covid19_open_data`
  WHERE
    location_key = 'US'                       -- United States, national level
    AND EXTRACT(MONTH FROM date) IN (3, 4)    -- only March and April (any year)
    AND new_confirmed IS NOT NULL
    AND cumulative_confirmed IS NOT NULL
),
max_day AS (
  SELECT
    date,
    growth_rate,
    ROW_NUMBER() OVER (ORDER BY growth_rate DESC) AS rn
  FROM
    us_daily
)
SELECT
  FORMAT_DATE('%m-%d', date) AS `MM-DD`
FROM
  max_day
WHERE
  rn = 1;