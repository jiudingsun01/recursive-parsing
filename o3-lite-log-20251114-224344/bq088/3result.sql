WITH weekly_us AS (
  -- Select United States weekly country-level records and convert dates & metrics
  SELECT
    DATE(`date`) AS week_date,
    SAFE_CAST(symptom_anxiety AS FLOAT64)   AS anxiety,
    SAFE_CAST(symptom_depression AS FLOAT64) AS depression
  FROM `bigquery-public-data.covid19_symptom_search.symptom_search_country_weekly`
  WHERE country_region_code = 'US'
    AND sub_region_1 IS NULL          -- ensure country-level rows
    AND `date` IS NOT NULL
),
period_avgs AS (
  -- Compute average symptom levels for each period
  SELECT
    CASE
      WHEN week_date >= '2019-01-01' AND week_date < '2020-01-01' THEN '2019_period'
      WHEN week_date >= '2020-01-01' AND week_date < '2021-01-01' THEN '2020_period'
    END AS period,
    AVG(anxiety)   AS avg_anxiety,
    AVG(depression) AS avg_depression
  FROM weekly_us
  WHERE week_date BETWEEN '2019-01-01' AND '2020-12-31'  -- limit to 2019 & 2020 calendar years
  GROUP BY period
)
-- Final report: averages for each period and % increase from 2019 to 2020
SELECT
  (SELECT avg_anxiety   FROM period_avgs WHERE period = '2019_period') AS avg_anxiety_2019,
  (SELECT avg_anxiety   FROM period_avgs WHERE period = '2020_period') AS avg_anxiety_2020,
  SAFE_DIVIDE(
      (SELECT avg_anxiety FROM period_avgs WHERE period = '2020_period')
    - (SELECT avg_anxiety FROM period_avgs WHERE period = '2019_period'),
      (SELECT avg_anxiety FROM period_avgs WHERE period = '2019_period')
  ) * 100 AS anxiety_percentage_increase,
  (SELECT avg_depression FROM period_avgs WHERE period = '2019_period') AS avg_depression_2019,
  (SELECT avg_depression FROM period_avgs WHERE period = '2020_period') AS avg_depression_2020,
  SAFE_DIVIDE(
      (SELECT avg_depression FROM period_avgs WHERE period = '2020_period')
    - (SELECT avg_depression FROM period_avgs WHERE period = '2019_period'),
      (SELECT avg_depression FROM period_avgs WHERE period = '2019_period')
  ) * 100 AS depression_percentage_increase