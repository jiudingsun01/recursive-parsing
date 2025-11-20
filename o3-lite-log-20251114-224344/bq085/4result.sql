-- COVID-19 confirmed cases (20-Apr-2020) and cases per 100,000 inhabitants (population 2020)
WITH country_map AS (
  -- Harmonise country names between the two datasets
  SELECT 'US'    AS country_region, 'USA' AS country_code, 'United States' AS country
  UNION ALL SELECT 'France',   'FRA', 'France'
  UNION ALL SELECT 'China',    'CHN', 'China'
  UNION ALL SELECT 'Italy',    'ITA', 'Italy'
  UNION ALL SELECT 'Spain',    'ESP', 'Spain'
  UNION ALL SELECT 'Germany',  'DEU', 'Germany'
  UNION ALL SELECT 'Iran',     'IRN', 'Iran'
),
covid AS (
  -- Total confirmed cases per country on 2020-04-20
  SELECT
    cm.country_region,
    SUM(s.confirmed) AS total_confirmed
  FROM `bigquery-public-data.covid19_jhu_csse.summary` AS s
  JOIN country_map AS cm
    ON s.country_region = cm.country_region
  WHERE s.date = '2020-04-20'
  GROUP BY cm.country_region
),
population AS (
  -- 2020 total population per country (World Bank indicator SP.POP.TOTL)
  SELECT
    cm.country_code,
    SUM(id.value) AS population_2020
  FROM `bigquery-public-data.world_bank_wdi.indicators_data` AS id
  JOIN country_map AS cm
    ON id.country_code = cm.country_code
  WHERE id.year = 2020
    AND id.indicator_code = 'SP.POP.TOTL'
  GROUP BY cm.country_code
)
SELECT
  cm.country,
  c.total_confirmed,
  ROUND((c.total_confirmed / p.population_2020) * 100000, 4) AS cases_per_100k
FROM country_map AS cm
JOIN covid       AS c ON cm.country_region = c.country_region
JOIN population  AS p ON cm.country_code   = p.country_code
ORDER BY cm.country;