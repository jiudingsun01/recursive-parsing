WITH country_mapping AS (
  SELECT * FROM UNNEST([
    STRUCT('US' AS country_region, 'USA' AS country_code, 'United States' AS country_name),
    ('France',  'FRA', 'France'),
    ('China',   'CHN', 'China'),
    ('Italy',   'ITA', 'Italy'),
    ('Spain',   'ESP', 'Spain'),
    ('Germany', 'DEU', 'Germany'),
    ('Iran',    'IRN', 'Iran')
  ])
),
-- 1. COVID-19 confirmed cases on 2020-04-20
cases AS (
  SELECT
    m.country_region,
    SUM(s.confirmed) AS total_confirmed
  FROM `bigquery-public-data.covid19_jhu_csse.summary` AS s
  JOIN country_mapping AS m
    ON s.country_region = m.country_region
  WHERE s.date = DATE '2020-04-20'
  GROUP BY m.country_region
),
-- 2. 2020 total population from World Bank (indicator SP.POP.TOTL)
population AS (
  SELECT
    m.country_region,
    SUM(id.value) AS population_2020   -- should be exactly one row per country, SUM for safety
  FROM `bigquery-public-data.world_bank_wdi.indicators_data` AS id
  JOIN country_mapping AS m
    ON id.country_code = m.country_code
  WHERE id.indicator_code = 'SP.POP.TOTL'
    AND id.year = 2020
  GROUP BY m.country_region
)
-- 3. Combine and compute cases per 100,000 people
SELECT
  c.country_region        AS country,
  c.total_confirmed       AS confirmed_cases_as_of_2020_04_20,
  p.population_2020       AS population_2020,
  ROUND(c.total_confirmed / p.population_2020 * 100000, 4) AS cases_per_100k_population
FROM cases AS c
JOIN population AS p
  ON c.country_region = p.country_region
ORDER BY country;