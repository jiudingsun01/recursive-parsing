WITH decadal_birth_rate AS (
  -- Average crude birth rate (per 1,000 people) for 1980-1989
  SELECT
    c.region,
    c.short_name             AS country_name,
    c.country_code,
    AVG(d.value)             AS avg_birth_rate_1980s
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`  AS d
  JOIN `bigquery-public-data.world_bank_wdi.country_summary`  AS c
    ON d.country_code = c.country_code
  WHERE d.indicator_code = 'SP.DYN.CBRT.IN'          -- crude birth rate
    AND d.year BETWEEN 1980 AND 1989                 -- the 1980s
    AND c.income_group LIKE 'High income%'           -- high-income economies
    AND c.region IS NOT NULL                         -- keep only real regions
  GROUP BY
    c.region,
    c.short_name,
    c.country_code
),
highest_in_region AS (
  -- Pick the high-income country with the highest average birth rate per region
  SELECT
    region,
    country_name,
    avg_birth_rate_1980s,
    ROW_NUMBER() OVER (PARTITION BY region
                       ORDER BY avg_birth_rate_1980s DESC) AS rn
  FROM decadal_birth_rate
)
SELECT
  region,
  country_name,
  ROUND(avg_birth_rate_1980s, 4) AS average_birth_rate_1980s
FROM highest_in_region
WHERE rn = 1
ORDER BY region;