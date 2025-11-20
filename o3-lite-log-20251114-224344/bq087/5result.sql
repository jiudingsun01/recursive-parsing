WITH nyc_anosmia_weekly AS (
  SELECT
    PARSE_DATE('%Y-%m-%d', `date`) AS week_start,
    CAST(`symptom_anosmia` AS FLOAT64) AS anosmia_value
  FROM `bigquery-public-data.covid19_symptom_search.symptom_search_sub_region_2_weekly`
  WHERE country_region_code = 'US'
    AND sub_region_1 = 'New York'
    AND sub_region_2 IN ('Bronx County',
                         'Queens County',
                         'Kings County',
                         'New York County',
                         'Richmond County')
    AND symptom_anosmia IS NOT NULL
),
yearly_avg AS (
  SELECT
    EXTRACT(YEAR FROM week_start) AS yr,
    AVG(anosmia_value) AS avg_weekly_anosmia
  FROM nyc_anosmia_weekly
  WHERE week_start BETWEEN '2019-01-01' AND '2020-12-31'
  GROUP BY yr
)
SELECT
  avg_2019,
  avg_2020,
  SAFE_DIVIDE(avg_2020 - avg_2019, avg_2019) * 100 AS percent_change
FROM (
  SELECT
    MAX(CASE WHEN yr = 2019 THEN avg_weekly_anosmia END) AS avg_2019,
    MAX(CASE WHEN yr = 2020 THEN avg_weekly_anosmia END) AS avg_2020
  FROM yearly_avg
);