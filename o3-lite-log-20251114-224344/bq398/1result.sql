SELECT
  indicator_name,
  indicator_code,
  MAX(value) AS max_debt_value
FROM
  `bigquery-public-data.world_bank_wdi.indicators_data`
WHERE
  country_code = 'RUS'            -- Russia
  AND indicator_code LIKE 'DT.%'  -- Debt-related indicators (codes start with DT.)
  AND value IS NOT NULL
GROUP BY
  indicator_name,
  indicator_code
ORDER BY
  max_debt_value DESC
LIMIT 3;