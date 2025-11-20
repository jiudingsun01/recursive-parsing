-- Top three debt-related indicators for Russia based on the highest value
WITH debt_rows AS (
  SELECT
    indicator_code,
    indicator_name,
    year,
    value
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE country_code = 'RUS'          -- Russia only
    AND value IS NOT NULL             -- keep valid data
    AND STARTS_WITH(indicator_code, 'DT.')   -- World Bank debt indicators begin with 'DT.'
),
latest_per_indicator AS (
  -- keep only the most recent data point for every indicator
  SELECT AS STRUCT
    indicator_code,
    ANY_VALUE(indicator_name) AS indicator_name,
    MAX_BY(value, year)       AS value,        -- value in the latest year
    MAX(year)                 AS year
  FROM debt_rows
  GROUP BY indicator_code
)
SELECT
  indicator_name,
  indicator_code,
  year,
  value
FROM latest_per_indicator
ORDER BY value DESC
LIMIT 3;