/*  Countries whose total population (SP.POP.TOTL)   and
    per-capita current health expenditure, PPP (SH.XPD.CHEX.PP.CD)
    both rose by more than 1 % from 2017 to 2018                */

WITH base AS (
  SELECT
    country_code,
    indicator_code,
    year,
    value
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code IN ('SP.POP.TOTL', 'SH.XPD.CHEX.PP.CD')
    AND year IN (2017, 2018)
    AND value IS NOT NULL
),

pop_growth AS (
  SELECT
    country_code,
    SAFE_DIVIDE(
      MAX(IF(year = 2018, value, NULL)) -
      MAX(IF(year = 2017, value, NULL)),
      MAX(IF(year = 2017, value, NULL))
    ) AS pop_growth
  FROM base
  WHERE indicator_code = 'SP.POP.TOTL'
  GROUP BY country_code
),

chex_growth AS (
  SELECT
    country_code,
    SAFE_DIVIDE(
      MAX(IF(year = 2018, value, NULL)) -
      MAX(IF(year = 2017, value, NULL)),
      MAX(IF(year = 2017, value, NULL))
    ) AS chex_growth
  FROM base
  WHERE indicator_code = 'SH.XPD.CHEX.PP.CD'
  GROUP BY country_code
)

SELECT
  COUNT(DISTINCT p.country_code) AS countries_with_growth_gt_1pct
FROM pop_growth  AS p
JOIN chex_growth AS h
  USING (country_code)
WHERE p.pop_growth  > 0.01
  AND h.chex_growth > 0.01;