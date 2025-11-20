WITH high_income_countries AS (
  SELECT
    country_code,
    region
  FROM
    `bigquery-public-data.world_bank_wdi.country_summary`
  WHERE
    income_group LIKE 'High income%'            -- keeps both “High income: OECD” and “High income: nonOECD”
    AND region IS NOT NULL                      -- exclude aggregates or undefined regions
),

birth_rate_80s AS (
  SELECT
    d.country_code,
    ANY_VALUE(d.country_name) AS country_name,
    AVG(d.value) AS avg_birth_rate
  FROM
    `bigquery-public-data.world_bank_wdi.indicators_data` d
  JOIN
    high_income_countries h
  ON
    d.country_code = h.country_code
  WHERE
    d.indicator_code = 'SP.DYN.CBRT.IN'         -- crude birth rate (per 1,000 people)
    AND d.year BETWEEN 1980 AND 1989            -- the 1980s
    AND d.value IS NOT NULL                     -- ensure data exists
  GROUP BY
    d.country_code
),

ranked AS (
  SELECT
    h.region,
    b.country_name,
    b.avg_birth_rate,
    ROW_NUMBER() OVER (PARTITION BY h.region ORDER BY b.avg_birth_rate DESC) AS rn
  FROM
    birth_rate_80s b
  JOIN
    high_income_countries h
  ON
    b.country_code = h.country_code
)

SELECT
  region,
  country_name AS highest_avg_birth_rate_country,
  ROUND(avg_birth_rate, 4) AS average_birth_rate_1980s
FROM
  ranked
WHERE
  rn = 1
ORDER BY
  region;