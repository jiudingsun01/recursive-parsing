WITH latest_debt AS (
  SELECT
    id.country_code,
    cs.short_name AS country,
    id.value AS debt,
    ROW_NUMBER() OVER (PARTITION BY id.country_code ORDER BY id.year DESC) AS rn
  FROM `bigquery-public-data.world_bank_wdi.indicators_data` AS id
  JOIN `bigquery-public-data.world_bank_wdi.country_summary` AS cs
    ON id.country_code = cs.country_code
  WHERE id.indicator_code = 'DT.DOD.DLXF.CD'   -- Long-term external debt stocks (current US$)
    AND id.value IS NOT NULL
    AND cs.region IS NOT NULL                  -- exclude aggregates without a region
)
SELECT
  country,
  debt AS total_long_term_external_debt_current_usd
FROM latest_debt
WHERE rn = 1                                   -- keep the latest year per country
ORDER BY debt DESC
LIMIT 10;