-- Calculate the percentage change in the average weekly search frequency
-- for “Anosmia” in the five NYC counties between 2019 and 2020
WITH filtered AS (
  -- Keep only the five NYC counties and the two years of interest
  SELECT
    PARSE_DATE('%Y-%m-%d', `date`)                      AS week_start,
    SAFE_CAST(symptom_anosmia AS FLOAT64)              AS anosmia
  FROM `bigquery-public-data.covid19_symptom_search.symptom_search_sub_region_2_weekly`
  WHERE country_region_code = 'US'
    AND sub_region_1 = 'New York'
    AND sub_region_2 IN ('Bronx County',
                         'Queens County',
                         'Kings County',
                         'New York County',
                         'Richmond County')
    AND `date` BETWEEN '2019-01-01' AND '2020-12-31'
),
weekly_cte AS (
  -- Average across the five counties for each epidemiological week
  SELECT
    week_start,
    EXTRACT(YEAR FROM week_start)           AS yr,
    AVG(anosmia)                            AS weekly_avg
  FROM filtered
  WHERE anosmia IS NOT NULL
  GROUP BY week_start, yr
),
yearly_cte AS (
  -- Average of the weekly means within each calendar year
  SELECT
    yr,
    AVG(weekly_avg) AS avg_weekly_anosmia
  FROM weekly_cte
  GROUP BY yr
)
SELECT
  -- Percentage change from 2019 to 2020
  ROUND(
    SAFE_DIVIDE(
      (MAX(CASE WHEN yr = 2020 THEN avg_weekly_anosmia END) -
       MAX(CASE WHEN yr = 2019 THEN avg_weekly_anosmia END)),
      MAX(CASE WHEN yr = 2019 THEN avg_weekly_anosmia END)
    ) * 100
  , 4) AS percent_change
FROM yearly_cte;