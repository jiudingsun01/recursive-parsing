WITH country_level AS (
  -- country-level data for the required date
  SELECT
    country_name,
    cumulative_confirmed,
    cumulative_recovered,
    SAFE_DIVIDE(cumulative_recovered, cumulative_confirmed) * 100 AS recovery_rate_pct
  FROM
    `bigquery-public-data.covid19_open_data.covid19_open_data`
  WHERE
        date = '2020-05-10'      -- snapshot date
    AND aggregation_level = 0    -- 0 = country level
    AND cumulative_confirmed > 50000           -- countries with > 50,000 cases
    AND cumulative_recovered IS NOT NULL       -- need recovered data
)

SELECT
  country_name,
  ROUND(recovery_rate_pct, 4) AS recovery_rate_percent
FROM
  country_level
ORDER BY
  recovery_rate_pct DESC
LIMIT 3;