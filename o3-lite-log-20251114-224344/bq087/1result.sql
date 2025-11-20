WITH nyc_anosmia_weekly AS (
  SELECT
    EXTRACT(YEAR FROM DATE(`date`)) AS yr,
    SAFE_CAST(symptom_anosmia AS FLOAT64) AS anosmia_value
  FROM `bigquery-public-data.covid19_symptom_search.symptom_search_sub_region_2_weekly`
  WHERE country_region_code = 'US'
    AND sub_region_1 = 'New York'
    AND sub_region_2 IN ('Bronx County','Queens County','Kings County','New York County','Richmond County')
    AND DATE(`date`) BETWEEN '2019-01-01' AND '2020-12-31'
),
yearly_avg AS (
  SELECT
    yr,
    AVG(anosmia_value) AS avg_weekly_anosmia
  FROM nyc_anosmia_weekly
  WHERE anosmia_value IS NOT NULL
  GROUP BY yr
)
SELECT
  ROUND(
    (avg_2020 - avg_2019) / avg_2019 * 100, 
    4
  ) AS percentage_change
FROM (
  SELECT
    MAX(CASE WHEN yr = 2019 THEN avg_weekly_anosmia END) AS avg_2019,
    MAX(CASE WHEN yr = 2020 THEN avg_weekly_anosmia END) AS avg_2020
  FROM yearly_avg
);