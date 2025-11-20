WITH us_weekly AS (
  SELECT
    PARSE_DATE('%Y-%m-%d', `date`) AS dt,
    CAST(`symptom_anxiety`   AS FLOAT64) AS anxiety,
    CAST(`symptom_depression` AS FLOAT64) AS depression
  FROM `bigquery-public-data.covid19_symptom_search.symptom_search_country_weekly`
  WHERE country_region_code = 'US'
    AND `date` BETWEEN '2019-01-01' AND '2020-12-31'
), period_avgs AS (
  SELECT
    CASE
      WHEN dt >= '2019-01-01' AND dt < '2020-01-01' THEN '2019_period'
      WHEN dt >= '2020-01-01' AND dt < '2021-01-01' THEN '2020_period'
    END AS period,
    AVG(anxiety)   AS avg_anxiety,
    AVG(depression) AS avg_depression
  FROM us_weekly
  GROUP BY period
), pivot AS (
  SELECT
    MAX(CASE WHEN period = '2019_period' THEN avg_anxiety END)   AS anxiety_2019,
    MAX(CASE WHEN period = '2020_period' THEN avg_anxiety END)   AS anxiety_2020,
    MAX(CASE WHEN period = '2019_period' THEN avg_depression END) AS depression_2019,
    MAX(CASE WHEN period = '2020_period' THEN avg_depression END) AS depression_2020
  FROM period_avgs
)
SELECT
  anxiety_2019,
  anxiety_2020,
  (anxiety_2020 - anxiety_2019) / anxiety_2019 * 100 AS anxiety_percentage_increase,
  depression_2019,
  depression_2020,
  (depression_2020 - depression_2019) / depression_2019 * 100 AS depression_percentage_increase
FROM pivot;