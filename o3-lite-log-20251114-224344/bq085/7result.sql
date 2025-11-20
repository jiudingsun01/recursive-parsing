-- COVID-19 confirmed cases on 2020-04-20 and cases per 100,000 inhabitants
WITH country_map AS (
  SELECT 'US'     AS covid_country, 'United States'      AS wb_country UNION ALL
  SELECT 'France' AS covid_country, 'France'             AS wb_country UNION ALL
  SELECT 'China'  AS covid_country, 'China'              AS wb_country UNION ALL
  SELECT 'Italy'  AS covid_country, 'Italy'              AS wb_country UNION ALL
  SELECT 'Spain'  AS covid_country, 'Spain'              AS wb_country UNION ALL
  SELECT 'Germany'AS covid_country, 'Germany'            AS wb_country UNION ALL
  SELECT 'Iran'   AS covid_country, 'Iran, Islamic Rep.' AS wb_country
),
-- total confirmed cases per country on 2020-04-20
cases AS (
  SELECT
    m.wb_country,
    SUM(s.confirmed) AS confirmed_cases
  FROM `bigquery-public-data.covid19_jhu_csse.summary` AS s
  JOIN country_map AS m
    ON s.country_region = m.covid_country
  WHERE s.date = '2020-04-20'
  GROUP BY m.wb_country
),
-- 2020 total population per country
pop AS (
  SELECT
    country_name      AS wb_country,
    SUM(value)        AS population_2020
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'SP.POP.TOTL'
    AND year = 2020
    AND country_name IN (SELECT wb_country FROM country_map)
  GROUP BY country_name
)
SELECT
  c.wb_country                     AS country,
  c.confirmed_cases,
  p.population_2020,
  ROUND(c.confirmed_cases / p.population_2020 * 100000, 4) AS cases_per_100k
FROM cases c
JOIN pop p
  ON c.wb_country = p.wb_country
ORDER BY country;