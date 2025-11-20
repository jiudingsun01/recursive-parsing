/*  Count of countries whose total population (SP.POP.TOTL) and
    per-capita current health expenditure, PPP (SH.XPD.CHEX.PP.CD)
    each rose by more than 1 percent from 2017 to 2018              */
WITH countries AS (          -- keep sovereign/economy entries only
  SELECT country_code
  FROM `bigquery-public-data.world_bank_wdi.country_summary`
  WHERE region IS NOT NULL
),

-- Population values for 2017 & 2018
pop AS (
  SELECT
    country_code,
    MAX(CASE WHEN year = 2017 THEN value END) AS pop_2017,
    MAX(CASE WHEN year = 2018 THEN value END) AS pop_2018
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'SP.POP.TOTL'
    AND year IN (2017, 2018)
  GROUP BY country_code
),

-- Health-expenditure per-capita (PPP) values for 2017 & 2018
health AS (
  SELECT
    country_code,
    MAX(CASE WHEN year = 2017 THEN value END) AS hexpcap_2017,
    MAX(CASE WHEN year = 2018 THEN value END) AS hexpcap_2018
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'SH.XPD.CHEX.PP.CD'
    AND year IN (2017, 2018)
  GROUP BY country_code
),

-- Compute percentage changes
changes AS (
  SELECT
    c.country_code,
    (pop_2018 - pop_2017) / NULLIF(pop_2017,0)        AS pop_growth,
    (hexpcap_2018 - hexpcap_2017) / NULLIF(hexpcap_2017,0) AS hexp_growth
  FROM countries AS c
  JOIN pop    USING (country_code)
  JOIN health USING (country_code)
  WHERE pop_2017    IS NOT NULL AND pop_2018    IS NOT NULL
    AND hexpcap_2017 IS NOT NULL AND hexpcap_2018 IS NOT NULL
)

SELECT COUNT(*) AS countries_with_both_increases
FROM changes
WHERE pop_growth  > 0.01    -- > 1% population increase
  AND hexp_growth > 0.01;   -- > 1% per-capita health-expenditure increase