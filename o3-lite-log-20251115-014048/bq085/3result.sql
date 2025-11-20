-- Total confirmed COVID-19 cases on 2020-04-20 and cases per 100,000 people (2020 population)
WITH pop_2020 AS (
  SELECT
    country_code,
    value AS population_2020
  FROM `bigquery-public-data.world_bank_wdi.indicators_data`
  WHERE indicator_code = 'SP.POP.TOTL'
    AND year = 2020
    AND country_code IN ('USA','FRA','CHN','ITA','ESP','DEU','IRN')
),
covid AS (
  SELECT
    country_region,
    SUM(confirmed) AS confirmed_cases
  FROM `bigquery-public-data.covid19_jhu_csse.summary`
  WHERE date = '2020-04-20'
    AND country_region IN ('US','France','China','Italy','Spain','Germany','Iran')
  GROUP BY country_region
),
xwalk AS (
  SELECT * FROM UNNEST([
    STRUCT('US' AS country_region, 'United States' AS country_display, 'USA' AS country_code),
    ('France',   'France',         'FRA'),
    ('China',    'China',          'CHN'),
    ('Italy',    'Italy',          'ITA'),
    ('Spain',    'Spain',          'ESP'),
    ('Germany',  'Germany',        'DEU'),
    ('Iran',     'Iran',           'IRN')
  ])
)
SELECT
  x.country_display                   AS country,
  c.confirmed_cases                   AS total_confirmed_cases,
  p.population_2020                   AS population_2020,
  ROUND(c.confirmed_cases / p.population_2020 * 100000, 4) AS cases_per_100k_population
FROM covid c
JOIN xwalk x
  ON c.country_region = x.country_region
JOIN pop_2020 p
  ON x.country_code = p.country_code
ORDER BY country;