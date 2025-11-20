WITH filtered AS (
  SELECT
    CAST(date AS DATE)                    AS dt,
    sub_region_2,
    SAFE_CAST(symptom_anosmia AS FLOAT64) AS anosmia
  FROM `bigquery-public-data.covid19_symptom_search.symptom_search_sub_region_2_weekly`
  WHERE country_region_code = 'US'
    AND sub_region_1        = 'New York'
    AND sub_region_2 IN ('Bronx County',
                         'Queens County',
                         'Kings County',
                         'New York County',
                         'Richmond County')
),
period_avg AS (
  SELECT
    CASE
      WHEN dt BETWEEN '2019-01-01' AND '2019-12-31' THEN '2019'
      WHEN dt BETWEEN '2020-01-01' AND '2020-12-31' THEN '2020'
    END                            AS period,
    AVG(anosmia)                   AS avg_anosmia
  FROM filtered
  WHERE dt BETWEEN '2019-01-01' AND '2020-12-31'
  GROUP BY period
),
pivot AS (
  SELECT
    MAX(CASE WHEN period = '2019' THEN avg_anosmia END) AS avg_2019,
    MAX(CASE WHEN period = '2020' THEN avg_anosmia END) AS avg_2020
  FROM period_avg
)
SELECT
  avg_2019,
  avg_2020,
  (avg_2020 - avg_2019) / avg_2019 * 100 AS percent_change
FROM pivot;