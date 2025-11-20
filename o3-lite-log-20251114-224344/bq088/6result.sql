WITH us_weekly AS (
  SELECT
    DATE(`date`) AS dt,
    SAFE_CAST(`symptom_anxiety` AS FLOAT64)    AS anxiety,
    SAFE_CAST(`symptom_depression` AS FLOAT64) AS depression
  FROM `bigquery-public-data.covid19_symptom_search.symptom_search_country_weekly`
  WHERE country_region_code = 'US'
    AND DATE(`date`) >= '2019-01-01'
    AND DATE(`date`) <  '2021-01-01'          -- cover both periods
),
averages AS (
  SELECT
    AVG(CASE WHEN dt >= '2019-01-01' AND dt < '2020-01-01' THEN anxiety END)    AS avg_anxiety_2019,
    AVG(CASE WHEN dt >= '2020-01-01' AND dt < '2021-01-01' THEN anxiety END)    AS avg_anxiety_2020,
    AVG(CASE WHEN dt >= '2019-01-01' AND dt < '2020-01-01' THEN depression END) AS avg_depr_2019,
    AVG(CASE WHEN dt >= '2020-01-01' AND dt < '2021-01-01' THEN depression END) AS avg_depr_2020
  FROM us_weekly
)
SELECT
  'anxiety'    AS symptom,
  ROUND(avg_anxiety_2019, 4) AS avg_2019,
  ROUND(avg_anxiety_2020, 4) AS avg_2020,
  ROUND(SAFE_DIVIDE(avg_anxiety_2020 - avg_anxiety_2019, avg_anxiety_2019) * 100, 4) AS percent_increase
FROM averages

UNION ALL

SELECT
  'depression' AS symptom,
  ROUND(avg_depr_2019, 4) AS avg_2019,
  ROUND(avg_depr_2020, 4) AS avg_2020,
  ROUND(SAFE_DIVIDE(avg_depr_2020 - avg_depr_2019, avg_depr_2019) * 100, 4) AS percent_increase
FROM averages;