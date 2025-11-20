-- Highest average crude birth rate (per 1,000 people) in the 1980s
-- among high-income countries, shown for each World Bank region
WITH country_birth_avg AS (
  SELECT
    cs.region,
    id.country_name,
    id.country_code,
    AVG(id.value) AS avg_birth_rate
  FROM `bigquery-public-data.world_bank_wdi.indicators_data` AS id
  JOIN `bigquery-public-data.world_bank_wdi.country_summary` AS cs
    ON id.country_code = cs.country_code
  WHERE id.indicator_code = 'SP.DYN.CBRT.IN'           -- crude birth rate
    AND id.year BETWEEN 1980 AND 1989                  -- the 1980s
    AND cs.income_group LIKE 'High income%'            -- high-income economies
    AND cs.region IS NOT NULL                          -- eliminate aggregates w/ no region
    AND cs.region NOT IN ('Aggregates')                -- exclude aggregate groups
    AND id.value IS NOT NULL                           -- keep only actual data points
  GROUP BY
    cs.region,
    id.country_name,
    id.country_code
),
ranked AS (
  SELECT
    region,
    country_name,
    ROUND(avg_birth_rate, 4) AS avg_birth_rate,
    ROW_NUMBER() OVER (PARTITION BY region ORDER BY avg_birth_rate DESC) AS rn
  FROM country_birth_avg
)
SELECT
  region,
  country_name,
  avg_birth_rate
FROM ranked
WHERE rn = 1
ORDER BY region;