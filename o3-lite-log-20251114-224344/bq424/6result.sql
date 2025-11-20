-- Top 10 countries (with an assigned World Bank region) by the latest reported
-- stock of long-term external debt (current US$).  Uses the smaller WDI table
-- to stay within the free-tier scan quota.

WITH debt AS (
  SELECT
    country_code,
    year,
    value
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'DT.DOD.DLXF.CD'    -- Long-term external debt, current US$
    AND value IS NOT NULL                    -- keep only valid values
),
latest_per_country AS (
  SELECT
    country_code,
    value AS latest_debt_usd,
    year   AS latest_year,
    ROW_NUMBER() OVER (PARTITION BY country_code ORDER BY year DESC) AS rn
  FROM debt
)

SELECT
  cs.short_name AS country_name,
  l.latest_debt_usd,
  l.latest_year
FROM latest_per_country AS l
JOIN `bigquery-public-data.world_bank_wdi.country_summary` AS cs
  ON l.country_code = cs.country_code
WHERE l.rn = 1                 -- most recent observation
  AND cs.region IS NOT NULL     -- exclude entries without a region
ORDER BY l.latest_debt_usd DESC
LIMIT 10;