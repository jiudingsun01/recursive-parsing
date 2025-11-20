WITH weekly_us AS (
  -- Pull weekly country–level records for the U.S. and keep only the needed columns
  SELECT
    DATE(date)                AS week_start,
    CAST(symptom_anxiety    AS FLOAT64)    AS anxiety,
    CAST(symptom_depression AS FLOAT64)    AS depression
  FROM `bigquery-public-data.covid19_symptom_search.symptom_search_country_weekly`
  WHERE country_region_code = 'US'
        AND DATE(date) >= '2019-01-01'      -- cover both periods; we will split later
        AND DATE(date) <  '2021-01-01'
), period_split AS (
  -- Assign each row to the correct period
  SELECT
    CASE
      WHEN week_start >= '2019-01-01' AND week_start < '2020-01-01' THEN '2019_period'
      WHEN week_start >= '2020-01-01' AND week_start < '2021-01-01' THEN '2020_period'
    END                                                         AS period,
    anxiety,
    depression
  FROM weekly_us
), period_avgs AS (
  -- Calculate average anxiety & depression for each period
  SELECT
    period,
    AVG(anxiety)    AS avg_anxiety,
    AVG(depression) AS avg_depression
  FROM period_split
  GROUP BY period
), pivot_avgs AS (
  -- Pivot the two period rows into columns for easier percentage-change math
  SELECT
    MAX(CASE WHEN period = '2019_period' THEN avg_anxiety END)    AS avg_anxiety_2019,
    MAX(CASE WHEN period = '2020_period' THEN avg_anxiety END)    AS avg_anxiety_2020,
    MAX(CASE WHEN period = '2019_period' THEN avg_depression END) AS avg_depression_2019,
    MAX(CASE WHEN period = '2020_period' THEN avg_depression END) AS avg_depression_2020
  FROM period_avgs
)
SELECT
  ROUND(avg_anxiety_2019,    4) AS avg_anxiety_2019,
  ROUND(avg_anxiety_2020,    4) AS avg_anxiety_2020,
  ROUND((avg_anxiety_2020 - avg_anxiety_2019) / avg_anxiety_2019 * 100, 4) AS anxiety_pct_increase,
  ROUND(avg_depression_2019, 4) AS avg_depression_2019,
  ROUND(avg_depression_2020, 4) AS avg_depression_2020,
  ROUND((avg_depression_2020 - avg_depression_2019) / avg_depression_2019 * 100, 4) AS depression_pct_increase
FROM pivot_avgs;