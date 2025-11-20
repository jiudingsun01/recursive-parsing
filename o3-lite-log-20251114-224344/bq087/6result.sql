WITH week_level AS (
  /* 1.  Average the five counties’ values for each week          */
  SELECT
    DATE(`date`)                         AS week_start ,
    AVG(CAST(symptom_anosmia AS FLOAT64)) AS avg_anosmia
  FROM `bigquery-public-data.covid19_symptom_search.symptom_search_sub_region_2_weekly`
  WHERE country_region_code = 'US'
    AND sub_region_1      = 'New York'
    AND sub_region_2 IN ( 'Bronx County',
                          'Queens County',
                          'Kings County',
                          'New York County',
                          'Richmond County')
    AND `date` BETWEEN '2019-01-01' AND '2020-12-31'
  GROUP BY week_start
),
year_level AS (
  /* 2.  Average the weekly values within each calendar year       */
  SELECT
    EXTRACT(YEAR FROM week_start) AS yr ,
    AVG(avg_anosmia)              AS yearly_mean_anosmia
  FROM week_level
  GROUP BY yr
),
change_calc AS (
  /* 3.  Pull 2019 and 2020 means and compute percentage change    */
  SELECT
    (y2020.yearly_mean_anosmia - y2019.yearly_mean_anosmia)
      / y2019.yearly_mean_anosmia * 100 AS pct_change
  FROM (SELECT yearly_mean_anosmia FROM year_level WHERE yr = 2019) AS y2019
  CROSS JOIN (SELECT yearly_mean_anosmia FROM year_level WHERE yr = 2020) AS y2020
)
SELECT pct_change
FROM change_calc;