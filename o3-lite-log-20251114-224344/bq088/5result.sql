WITH us_weekly AS (
  SELECT
    DATE(`date`) AS week_start,
    SAFE_CAST(symptom_anxiety AS FLOAT64)     AS anxiety,
    SAFE_CAST(symptom_depression AS FLOAT64)  AS depression
  FROM `bigquery-public-data.covid19_symptom_search.symptom_search_country_weekly`
  WHERE country_region_code = 'US'
),
period_avgs AS (
  SELECT
    '2019' AS period,
    AVG(anxiety)   AS avg_anxiety,
    AVG(depression) AS avg_depression
  FROM us_weekly
  WHERE week_start >= '2019-01-01' AND week_start < '2020-01-01'

  UNION ALL

  SELECT
    '2020' AS period,
    AVG(anxiety)   AS avg_anxiety,
    AVG(depression) AS avg_depression
  FROM us_weekly
  WHERE week_start >= '2020-01-01' AND week_start < '2021-01-01'
),
pivot AS (
  SELECT
    MAX(IF(period = '2019', avg_anxiety, NULL))     AS anxiety_2019,
    MAX(IF(period = '2020', avg_anxiety, NULL))     AS anxiety_2020,
    MAX(IF(period = '2019', avg_depression, NULL))  AS depression_2019,
    MAX(IF(period = '2020', avg_depression, NULL))  AS depression_2020
  FROM period_avgs
)
SELECT
  anxiety_2019,
  anxiety_2020,
  100.0 * (anxiety_2020 - anxiety_2019) / anxiety_2019 AS anxiety_pct_increase,
  depression_2019,
  depression_2020,
  100.0 * (depression_2020 - depression_2019) / depression_2019 AS depression_pct_increase
FROM pivot;