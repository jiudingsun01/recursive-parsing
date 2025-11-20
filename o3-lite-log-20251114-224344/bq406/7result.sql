-- Growth rates (2014 → 2024) for overall Google workforce
WITH base AS (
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
  -- Assemble the 2014 and 2024 values side-by-side for each metric
  SELECT 'race_asian'            AS metric,
         MAX(CASE WHEN report_year = 2014 THEN race_asian            END) AS value_2014,
         MAX(CASE WHEN report_year = 2024 THEN race_asian            END) AS value_2024
  FROM base
  UNION ALL
  SELECT 'race_black',           MAX(CASE WHEN report_year = 2014 THEN race_black           END), MAX(CASE WHEN report_year = 2024 THEN race_black           END) FROM base
  UNION ALL
  SELECT 'race_hispanic_latinx', MAX(CASE WHEN report_year = 2014 THEN race_hispanic_latinx END), MAX(CASE WHEN report_year = 2024 THEN race_hispanic_latinx END) FROM base
  UNION ALL
  SELECT 'race_native_american', MAX(CASE WHEN report_year = 2014 THEN race_native_american END), MAX(CASE WHEN report_year = 2024 THEN race_native_american END) FROM base
  UNION ALL
  SELECT 'race_white',           MAX(CASE WHEN report_year = 2014 THEN race_white           END), MAX(CASE WHEN report_year = 2024 THEN race_white           END) FROM base
  UNION ALL
  SELECT 'gender_us_women',      MAX(CASE WHEN report_year = 2014 THEN gender_us_women      END), MAX(CASE WHEN report_year = 2024 THEN gender_us_women      END) FROM base
  UNION ALL
  SELECT 'gender_us_men',        MAX(CASE WHEN report_year = 2014 THEN gender_us_men        END), MAX(CASE WHEN report_year = 2024 THEN gender_us_men        END) FROM base
  UNION ALL
  SELECT 'gender_global_women',  MAX(CASE WHEN report_year = 2014 THEN gender_global_women  END), MAX(CASE WHEN report_year = 2024 THEN gender_global_women  END) FROM base
  UNION ALL
  SELECT 'gender_global_men',    MAX(CASE WHEN report_year = 2014 THEN gender_global_men    END), MAX(CASE WHEN report_year = 2024 THEN gender_global_men    END) FROM base
)
SELECT
  metric,
  value_2014,
  value_2024,
  SAFE_DIVIDE(value_2024 - value_2014, value_2014) AS growth_rate
FROM metrics
ORDER BY metric;