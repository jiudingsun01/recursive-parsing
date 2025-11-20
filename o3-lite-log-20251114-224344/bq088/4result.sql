WITH period_data AS (
  SELECT
    CASE
      WHEN DATE(`date`) BETWEEN '2019-01-01' AND '2019-12-31' THEN '2019'
      WHEN DATE(`date`) BETWEEN '2020-01-01' AND '2020-12-31' THEN '2020'
    END AS period,
    SAFE_CAST(symptom_anxiety   AS FLOAT64) AS anxiety,
    SAFE_CAST(symptom_depression AS FLOAT64) AS depression
  FROM `bigquery-public-data.covid19_symptom_search.symptom_search_country_weekly`
  WHERE country_region_code = 'US'
    AND DATE(`date`) >= '2019-01-01'
    AND DATE(`date`) <  '2021-01-01'
    -- keep only the two periods of interest
    AND (DATE(`date`) < '2020-01-01' OR DATE(`date`) >= '2020-01-01')
),

period_avgs AS (
  SELECT
    period,
    AVG(anxiety)    AS avg_anxiety,
    AVG(depression) AS avg_depression
  FROM period_data
  WHERE period IS NOT NULL
  GROUP BY period
),

pivot_avgs AS (
  SELECT
    MAX(CASE WHEN period = '2019' THEN avg_anxiety    END) AS anxiety_2019,
    MAX(CASE WHEN period = '2020' THEN avg_anxiety    END) AS anxiety_2020,
    MAX(CASE WHEN period = '2019' THEN avg_depression END) AS depression_2019,
    MAX(CASE WHEN period = '2020' THEN avg_depression END) AS depression_2020
  FROM period_avgs
)

SELECT
  ROUND(anxiety_2019,    4) AS avg_anxiety_2019,
  ROUND(anxiety_2020,    4) AS avg_anxiety_2020,
  ROUND(depression_2019, 4) AS avg_depression_2019,
  ROUND(depression_2020, 4) AS avg_depression_2020,
  ROUND((anxiety_2020 - anxiety_2019) / anxiety_2019 * 100, 4)    AS pct_increase_anxiety,
  ROUND((depression_2020 - depression_2019) / depression_2019 * 100, 4) AS pct_increase_depression
FROM pivot_avgs;