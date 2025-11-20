WITH high_income_countries AS (
  -- list of individual high-income countries and their regions
  SELECT
    country_code,
    short_name      AS country_name,
    region
  FROM `bigquery-public-data.world_bank_wdi.country_summary`
  WHERE income_group = 'High income'
        AND region IS NOT NULL          -- ignore aggregates with no region
),
birth_rate_80s AS (
  -- crude birth-rate observations for 1980-1989
  SELECT
    country_code,
    value
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'SP.DYN.CBRT.IN'
        AND year BETWEEN 1980 AND 1989
        AND value IS NOT NULL
),
country_decade_avg AS (
  -- average crude birth rate for each high-income country over the 1980s
  SELECT
    h.region,
    h.country_name,
    AVG(b.value) AS avg_birth_rate
  FROM high_income_countries h
  JOIN birth_rate_80s b
    ON h.country_code = b.country_code
  GROUP BY h.region, h.country_name
),
ranked AS (
  -- rank countries within each region by their average birth rate
  SELECT
    region,
    country_name,
    avg_birth_rate,
    ROW_NUMBER() OVER (PARTITION BY region ORDER BY avg_birth_rate DESC) AS rn
  FROM country_decade_avg
)
-- highest-average crude birth-rate country in each region
SELECT
  region,
  country_name,
  ROUND(avg_birth_rate, 4) AS average_crude_birth_rate_1980s
FROM ranked
WHERE rn = 1
ORDER BY region;