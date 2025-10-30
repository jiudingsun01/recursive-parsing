WITH daily_new_cases AS (
  SELECT
    date,
    state_name,
    confirmed_cases - LAG(confirmed_cases) OVER (PARTITION BY state_name ORDER BY date) AS new_cases
  FROM
    `bigquery-public-data.covid19_nyt.us_states`
  WHERE
    date BETWEEN '2020-03-01' AND '2020-05-31'
),
top5_states_per_day AS (
  SELECT
    date,
    state_name,
    new_cases,
    ROW_NUMBER() OVER (PARTITION BY date ORDER BY new_cases DESC, state_name) AS daily_rank
  FROM
    daily_new_cases
  WHERE
    new_cases IS NOT NULL
),
state_top5_counts AS (
  SELECT
    state_name,
    COUNT(*) AS top5_count
  FROM
    top5_states_per_day
  WHERE
    daily_rank <= 5
  GROUP BY
    state_name
)
SELECT
  state_name,
  top5_count
FROM
  state_top5_counts
ORDER BY
  top5_count DESC, state_name