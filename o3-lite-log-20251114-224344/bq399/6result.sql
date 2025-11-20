-- Highest average (1980-1989) crude birth rate among HIGH-INCOME countries
-- for every World Bank geographic region
WITH high_income_countries AS (
  SELECT
    country_code,
    short_name   AS country_name,
    region
  FROM `bigquery-public-data.world_bank_wdi.country_summary`
  WHERE income_group = 'High income'
    AND region IS NOT NULL
    AND region NOT IN ('Aggregates')          -- exclude non-regional aggregates
),

birth_rates_80s AS (
  SELECT
    country_code,
    year,
    value
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'SP.DYN.CBRT.IN'     -- crude birth rate (per 1,000 people)
    AND year BETWEEN 1980 AND 1989
    AND value IS NOT NULL
),

avg_birth_rate AS (
  SELECT
    br.country_code,
    AVG(br.value) AS avg_birth_rate
  FROM birth_rates_80s br
  GROUP BY br.country_code
),

region_country_avg AS (
  SELECT
    hic.region,
    hic.country_name,
    aba.avg_birth_rate
  FROM high_income_countries hic
  JOIN avg_birth_rate aba
    ON hic.country_code = aba.country_code
),

ranked AS (
  SELECT
    region,
    country_name,
    avg_birth_rate,
    ROW_NUMBER() OVER (PARTITION BY region ORDER BY avg_birth_rate DESC) AS rn
  FROM region_country_avg
)

SELECT
  region,
  country_name           AS highest_birth_rate_country,
  ROUND(avg_birth_rate, 4) AS average_crude_birth_rate_1980s
FROM ranked
WHERE rn = 1
ORDER BY region;