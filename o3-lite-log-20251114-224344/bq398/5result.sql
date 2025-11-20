WITH rus_debt AS (
  -- Keep only Russia’s debt-related series and pick the most recent value for each indicator
  SELECT
    indicator_name,
    indicator_code,
    value,
    year,
    ROW_NUMBER() OVER (PARTITION BY indicator_code ORDER BY year DESC) AS rn
  FROM
    `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE
    country_code = 'RUS'          -- Russia
    AND indicator_code LIKE 'DT.%' -- Debt-related indicators
    AND value IS NOT NULL
)
SELECT
  indicator_name,
  indicator_code,
  year AS latest_year,
  value AS debt_value
FROM
  rus_debt
WHERE
  rn = 1                          -- keep only the latest year per indicator
ORDER BY
  debt_value DESC                 -- highest debt values first
LIMIT 3;                          -- top three indicators