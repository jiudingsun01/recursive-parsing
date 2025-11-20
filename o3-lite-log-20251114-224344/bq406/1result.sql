-- Growth rates for race & gender shares in Google’s overall workforce
-- between 2014 (baseline) and 2024.

WITH overall AS (
  SELECT
    report_year,
    race_asian,
    race_black,
    race_hispanic_latinx,
    race_native_american,
    race_white,
    gender_us_women,
    gender_us_men,
    gender_global_women,
    gender_global_men
  FROM `bigquery-public-data.google_dei.dar_non_intersectional_representation`
  WHERE workforce = 'overall'
    AND report_year IN (2014, 2024)
),
metrics AS (
  SELECT 'race_asian'           AS metric, 
         MAX(IF(report_year = 2014, race_asian, NULL))           AS value_2014,
         MAX(IF(report_year = 2024, race_asian, NULL))           AS value_2024
  FROM overall UNION ALL
  SELECT 'race_black',          
         MAX(IF(report_year = 2014, race_black, NULL)),
         MAX(IF(report_year = 2024, race_black, NULL))
  FROM overall UNION ALL
  SELECT 'race_hispanic_latinx',
         MAX(IF(report_year = 2014, race_hispanic_latinx, NULL)),
         MAX(IF(report_year = 2024, race_hispanic_latinx, NULL))
  FROM overall UNION ALL
  SELECT 'race_native_american',
         MAX(IF(report_year = 2014, race_native_american, NULL)),
         MAX(IF(report_year = 2024, race_native_american, NULL))
  FROM overall UNION ALL
  SELECT 'race_white',
         MAX(IF(report_year = 2014, race_white, NULL)),
         MAX(IF(report_year = 2024, race_white, NULL))
  FROM overall UNION ALL
  SELECT 'gender_us_women',
         MAX(IF(report_year = 2014, gender_us_women, NULL)),
         MAX(IF(report_year = 2024, gender_us_women, NULL))
  FROM overall UNION ALL
  SELECT 'gender_us_men',
         MAX(IF(report_year = 2014, gender_us_men, NULL)),
         MAX(IF(report_year = 2024, gender_us_men, NULL))
  FROM overall UNION ALL
  SELECT 'gender_global_women',
         MAX(IF(report_year = 2014, gender_global_women, NULL)),
         MAX(IF(report_year = 2024, gender_global_women, NULL))
  FROM overall UNION ALL
  SELECT 'gender_global_men',
         MAX(IF(report_year = 2014, gender_global_men, NULL)),
         MAX(IF(report_year = 2024, gender_global_men, NULL))
  FROM overall
)
SELECT
  metric,
  value_2014,
  value_2024,
  ROUND( (value_2024 - value_2014) / value_2014 * 100 , 4) AS growth_rate_percentage
FROM metrics
ORDER BY metric;