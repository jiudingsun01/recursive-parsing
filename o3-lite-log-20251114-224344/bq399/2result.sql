WITH birth_rates AS (
  -- 1.  Crude birth rate data for high-income countries in the 1980s
  SELECT
    ind.country_code,
    ind.country_name,
    cs.region,
    AVG(ind.value) AS avg_birth_rate
  FROM `bigquery-public-data.world_bank_wdi.indicators_data` AS ind
  JOIN `bigquery-public-data.world_bank_wdi.country_summary` AS cs
    ON ind.country_code = cs.country_code
  WHERE ind.indicator_code = 'SP.DYN.CBRT.IN'           -- crude birth rate (per 1,000 people)
    AND ind.year BETWEEN 1980 AND 1989                  -- 1980-1989 inclusive
    AND cs.income_group LIKE 'High income%'             -- keep only high-income economies
    AND cs.region IS NOT NULL                           -- exclude economies without a region
    AND cs.region <> 'Aggregates'                       -- drop aggregate “regions”
  GROUP BY
    ind.country_code,
    ind.country_name,
    cs.region
),
ranked AS (
  -- 2.  Rank countries within each region by highest average birth rate
  SELECT
    region,
    country_name,
    ROUND(avg_birth_rate, 4) AS avg_birth_rate,
    ROW_NUMBER() OVER (PARTITION BY region
                       ORDER BY avg_birth_rate DESC, country_name) AS rn
  FROM birth_rates
)
-- 3.  Pick top-ranked country per region
SELECT
  region,
  country_name AS highest_birth_rate_country,
  avg_birth_rate
FROM ranked
WHERE rn = 1
ORDER BY region;