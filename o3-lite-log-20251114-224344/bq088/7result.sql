WITH usa_weekly AS (
  SELECT
    -- classify each record into one of the two periods of interest
    CASE
      WHEN DATE(`date`) >= '2019-01-01' AND DATE(`date`) < '2020-01-01' THEN '2019'
      WHEN DATE(`date`) >= '2020-01-01' AND DATE(`date`) < '2021-01-01' THEN '2020'
    END AS period,
    SAFE_CAST(symptom_anxiety    AS FLOAT64)   AS anxiety_val,
    SAFE_CAST(symptom_depression AS FLOAT64)   AS depression_val
  FROM `bigquery-public-data.covid19_symptom_search.symptom_search_country_weekly`
  WHERE country_region_code = 'US'
    AND DATE(`date`) BETWEEN '2019-01-01' AND '2020-12-31'   -- keep rows for both periods
    AND (symptom_anxiety IS NOT NULL OR symptom_depression IS NOT NULL)
),
agg AS (
  -- compute average anxiety and depression for each period
  SELECT
    period,
    AVG(anxiety_val)    AS avg_anxiety,
    AVG(depression_val) AS avg_depression
  FROM usa_weekly
  GROUP BY period
),
pivoted AS (
  -- bring the two periods onto the same row
  SELECT
    (SELECT avg_anxiety    FROM agg WHERE period = '2019') AS anxiety_2019,
    (SELECT avg_anxiety    FROM agg WHERE period = '2020') AS anxiety_2020,
    (SELECT avg_depression FROM agg WHERE period = '2019') AS depression_2019,
    (SELECT avg_depression FROM agg WHERE period = '2020') AS depression_2020
)
-- final result: averages and percentage increases
SELECT
  'anxiety'    AS symptom,
  anxiety_2019 AS avg_2019,
  anxiety_2020 AS avg_2020,
  (anxiety_2020 - anxiety_2019) / anxiety_2019 * 100 AS percent_increase
FROM pivoted

UNION ALL

SELECT
  'depression'           AS symptom,
  depression_2019        AS avg_2019,
  depression_2020        AS avg_2020,
  (depression_2020 - depression_2019) / depression_2019 * 100 AS percent_increase
FROM pivoted;