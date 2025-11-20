SELECT
  COUNT(DISTINCT indicator_code) AS zero_debt_indicators
FROM
  `bigquery-public-data.world_bank_wdi.indicators_data`
WHERE
  country_code = 'RUS'     -- Russia
  AND indicator_code LIKE 'DT.%'   -- debt-related indicators
  AND value = 0            -- value equals 0 (non-NULL)