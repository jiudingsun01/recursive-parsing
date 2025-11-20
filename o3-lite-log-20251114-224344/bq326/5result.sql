-- Count of countries whose population AND per–capita current health expenditure (PPP)
-- each grew by more than 1 percent from 2017 to 2018
WITH pop_change AS (
  SELECT
    country_code,
    CAST(year_2017 AS FLOAT64) AS pop_2017,
    CAST(year_2018 AS FLOAT64) AS pop_2018,
    (CAST(year_2018 AS FLOAT64) - CAST(year_2017 AS FLOAT64))
      / CAST(year_2017 AS FLOAT64) AS pop_growth
  FROM `bigquery-public-data.world_bank_global_population.population_by_country`
  WHERE year_2017 IS NOT NULL
    AND year_2018 IS NOT NULL
    AND year_2017 > 0
),
health_change AS (
  SELECT
    country_code,
    MAX(CASE WHEN year = 2017 THEN value END) AS chexp_2017,
    MAX(CASE WHEN year = 2018 THEN value END) AS chexp_2018
  FROM `bigquery-public-data.world_bank_health_population.health_nutrition_population`
  WHERE indicator_code = 'SH.XPD.CHEX.PP.CD'
    AND year IN (2017, 2018)
  GROUP BY country_code
),
health_change_rates AS (
  SELECT
    country_code,
    chexp_2017,
    chexp_2018,
    (chexp_2018 - chexp_2017) / chexp_2017 AS chexp_growth
  FROM health_change
  WHERE chexp_2017 IS NOT NULL
    AND chexp_2018 IS NOT NULL
    AND chexp_2017 > 0
)
SELECT
  COUNT(DISTINCT p.country_code) AS countries_with_both_growth_gt_1pct
FROM pop_change AS p
JOIN health_change_rates AS h
  ON p.country_code = h.country_code
WHERE p.pop_growth  > 0.01   -- population grew by more than 1%
  AND h.chexp_growth > 0.01; -- health expenditure per capita (PPP) grew by more than 1%