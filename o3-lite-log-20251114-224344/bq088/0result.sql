WITH us_weekly AS (
  -- Select weekly records for the United States and cast symptom values to FLOAT64
  SELECT
    DATE(`date`) AS dt,
    CAST(symptom_anxiety    AS FLOAT64) AS anxiety,
    CAST(symptom_depression AS FLOAT64) AS depression
  FROM `bigquery-public-data.covid19_symptom_search.symptom_search_country_weekly`
  WHERE country_region_code = 'US'
),
period_flagged AS (
  -- Tag each record with its corresponding period (2019 or 2020)
  SELECT
    CASE
      WHEN dt >= '2019-01-01' AND dt < '2020-01-01' THEN '2019_period'
      WHEN dt >= '2020-01-01' AND dt < '2021-01-01' THEN '2020_period'
    END AS period,
    anxiety,
    depression
  FROM us_weekly
  WHERE dt >= '2019-01-01' AND dt < '2021-01-01'
),
avg_by_period AS (
  -- Compute average anxiety and depression for each period
  SELECT
    period,
    AVG(anxiety)    AS avg_anxiety,
    AVG(depression) AS avg_depression
  FROM period_flagged
  GROUP BY period
)
-- Final output with averages and percentage increases
SELECT
  (SELECT avg_anxiety    FROM avg_by_period WHERE period = '2019_period') AS avg_anxiety_2019,
  (SELECT avg_anxiety    FROM avg_by_period WHERE period = '2020_period') AS avg_anxiety_2020,
  ((SELECT avg_anxiety FROM avg_by_period WHERE period = '2020_period') -
   (SELECT avg_anxiety FROM avg_by_period WHERE period = '2019_period')) /
   (SELECT avg_anxiety FROM avg_by_period WHERE period = '2019_period') * 100  AS anxiety_pct_increase,
  (SELECT avg_depression FROM avg_by_period WHERE period = '2019_period') AS avg_depression_2019,
  (SELECT avg_depression FROM avg_by_period WHERE period = '2020_period') AS avg_depression_2020,
  ((SELECT avg_depression FROM avg_by_period WHERE period = '2020_period') -
   (SELECT avg_depression FROM avg_by_period WHERE period = '2019_period')) /
   (SELECT avg_depression FROM avg_by_period WHERE period = '2019_period') * 100 AS depression_pct_increase
;