WITH
  -- Average weekly 'Anosmia' search frequency for the five NYC counties in 2019
  anosmia_2019 AS (
    SELECT
      AVG(CAST(symptom_anosmia AS FLOAT64)) AS avg_anosmia_2019
    FROM
      `bigquery-public-data.covid19_symptom_search.symptom_search_sub_region_2_weekly`
    WHERE
      sub_region_1 = 'New York'
      AND sub_region_2 IN ('Bronx County',
                           'Queens County',
                           'Kings County',
                           'New York County',
                           'Richmond County')
      AND DATE(date) BETWEEN '2019-01-01' AND '2019-12-31'
  ),

  -- Average weekly 'Anosmia' search frequency for the five NYC counties in 2020
  anosmia_2020 AS (
    SELECT
      AVG(CAST(symptom_anosmia AS FLOAT64)) AS avg_anosmia_2020
    FROM
      `bigquery-public-data.covid19_symptom_search.symptom_search_sub_region_2_weekly`
    WHERE
      sub_region_1 = 'New York'
      AND sub_region_2 IN ('Bronx County',
                           'Queens County',
                           'Kings County',
                           'New York County',
                           'Richmond County')
      AND DATE(date) BETWEEN '2020-01-01' AND '2020-12-31'
  )

-- Calculate the percentage change between 2020 and 2019
SELECT
  avg_anosmia_2019,
  avg_anosmia_2020,
  (avg_anosmia_2020 - avg_anosmia_2019) / avg_anosmia_2019 * 100 AS percent_change
FROM
  anosmia_2019
CROSS JOIN
  anosmia_2020;