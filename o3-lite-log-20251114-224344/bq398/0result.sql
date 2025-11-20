-- Top 3 debt-related indicators for Russia (highest recorded values)
WITH rus_debt AS (
  SELECT
    indicator_name,
    indicator_code,
    MAX(value) AS max_debt_value
  FROM
    `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE
    country_code = 'RUS'                  -- Russia
    AND value IS NOT NULL
    AND LEFT(indicator_code, 3) = 'DT.'   -- debt-related indicators start with 'DT.'
  GROUP BY
    indicator_name,
    indicator_code
)
SELECT
  indicator_name,
  indicator_code,
  max_debt_value
FROM
  rus_debt
ORDER BY
  max_debt_value DESC
LIMIT 3;