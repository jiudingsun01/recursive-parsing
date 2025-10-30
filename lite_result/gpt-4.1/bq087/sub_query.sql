SELECT
  date,
  AVG(CAST(symptom_anosmia AS FLOAT64)) AS avg_symptom_anosmia
FROM
  `bigquery-public-data.covid19_symptom_search.symptom_search_sub_region_2_weekly`
WHERE
  country_region = 'United States'
  AND sub_region_1 = 'New York'
  AND sub_region_2 IN ('Bronx County', 'Queens County', 'Kings County', 'New York County', 'Richmond County')
  AND DATE(date) BETWEEN '2019-01-01' AND '2020-12-31'
  AND symptom_anosmia IS NOT NULL
GROUP BY
  date
ORDER BY
  date