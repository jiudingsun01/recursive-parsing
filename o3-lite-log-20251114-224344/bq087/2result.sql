WITH filtered AS (
  SELECT
    DATE(date) AS week_start,
    CAST(symptom_anosmia AS FLOAT64) AS anosmia_value
  FROM `bigquery-public-data.covid19_symptom_search.symptom_search_sub_region_2_weekly`
  WHERE sub_region_1 = 'New York'
    AND sub_region_2 IN ('Bronx County',
                         'Queens County',
                         'Kings County',
                         'New York County',
                         'Richmond County')
    AND symptom_anosmia IS NOT NULL
    AND DATE(date) BETWEEN '2019-01-01' AND '2020-12-31'
),
yearly_avg AS (
  SELECT
    EXTRACT(YEAR FROM week_start) AS yr,
    AVG(anosmia_value) AS avg_weekly_anosmia
  FROM filtered
  GROUP BY yr
)
SELECT
  y2019.avg_weekly_anosmia AS avg_2019,
  y2020.avg_weekly_anosmia AS avg_2020,
  ROUND(
    (y2020.avg_weekly_anosmia - y2019.avg_weekly_anosmia) / y2019.avg_weekly_anosmia * 100,
    4
  ) AS percentage_change
FROM
  (SELECT avg_weekly_anosmia FROM yearly_avg WHERE yr = 2019) AS y2019,
  (SELECT avg_weekly_anosmia FROM yearly_avg WHERE yr = 2020) AS y2020;