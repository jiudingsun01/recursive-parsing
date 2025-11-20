WITH country_daily AS (
  -- country–level figures for the required date
  SELECT
    country_name,
    cumulative_confirmed,
    cumulative_recovered
  FROM
    `bigquery-public-data.covid19_open_data.covid19_open_data`
  WHERE
    date = '2020-05-10'
    AND aggregation_level = 0          -- 0 = national total
),

qualified AS (
  -- keep only countries with > 50,000 confirmed cases
  SELECT
    country_name,
    SAFE_DIVIDE(cumulative_recovered, cumulative_confirmed) * 100 AS recovery_rate_pct
  FROM
    country_daily
  WHERE
    cumulative_confirmed > 50000
    AND cumulative_recovered IS NOT NULL
)

-- top-3 highest recovery rates
SELECT
  country_name,
  ROUND(recovery_rate_pct, 4) AS recovery_rate_percent
FROM
  qualified
ORDER BY
  recovery_rate_percent DESC
LIMIT 3;