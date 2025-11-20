WITH high_income_countries AS (
  SELECT
    country_code,
    short_name AS country_name,
    region
  FROM
    `bigquery-public-data.world_bank_wdi.country_summary`
  WHERE
    income_group LIKE 'High income%'          -- keep all high-income categories
    AND region IS NOT NULL                    -- exclude aggregates with no region
),

country_80s_birthrates AS (
  SELECT
    hic.region,
    hic.country_name,
    hic.country_code,
    AVG(id.value) AS avg_birth_rate_1980s
  FROM
    `bigquery-public-data.world_bank_wdi.indicators_data` AS id
  JOIN
    high_income_countries AS hic
  ON
    id.country_code = hic.country_code
  WHERE
    id.indicator_code = 'SP.DYN.CBRT.IN'      -- crude birth rate (per 1,000 people)
    AND id.year BETWEEN 1980 AND 1989         -- the 1980s
    AND id.value IS NOT NULL                  -- exclude missing values
  GROUP BY
    hic.region,
    hic.country_name,
    hic.country_code
),

ranked AS (
  SELECT
    region,
    country_name,
    avg_birth_rate_1980s,
    ROW_NUMBER() OVER (PARTITION BY region ORDER BY avg_birth_rate_1980s DESC) AS rn
  FROM
    country_80s_birthrates
)

SELECT
  region,
  country_name,
  ROUND(avg_birth_rate_1980s, 4) AS average_crude_birth_rate_1980s
FROM
  ranked
WHERE
  rn = 1
ORDER BY
  region;