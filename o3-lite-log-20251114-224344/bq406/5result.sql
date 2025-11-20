WITH base AS (
  -- Pull only the two years we need for the OVERALL workforce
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
pivot AS (
  -- Turn the two-row table (2014 & 2024) into one wide row
  SELECT
    MAX(IF(report_year = 2014, race_asian, NULL))           AS asian_2014,
    MAX(IF(report_year = 2024, race_asian, NULL))           AS asian_2024,
    MAX(IF(report_year = 2014, race_black, NULL))           AS black_2014,
    MAX(IF(report_year = 2024, race_black, NULL))           AS black_2024,
    MAX(IF(report_year = 2014, race_hispanic_latinx, NULL)) AS latinx_2014,
    MAX(IF(report_year = 2024, race_hispanic_latinx, NULL)) AS latinx_2024,
    MAX(IF(report_year = 2014, race_native_american, NULL)) AS native_2014,
    MAX(IF(report_year = 2024, race_native_american, NULL)) AS native_2024,
    MAX(IF(report_year = 2014, race_white, NULL))           AS white_2014,
    MAX(IF(report_year = 2024, race_white, NULL))           AS white_2024,
    MAX(IF(report_year = 2014, gender_us_women, NULL))      AS us_women_2014,
    MAX(IF(report_year = 2024, gender_us_women, NULL))      AS us_women_2024,
    MAX(IF(report_year = 2014, gender_us_men, NULL))        AS us_men_2014,
    MAX(IF(report_year = 2024, gender_us_men, NULL))        AS us_men_2024,
    MAX(IF(report_year = 2014, gender_global_women, NULL))  AS global_women_2014,
    MAX(IF(report_year = 2024, gender_global_women, NULL))  AS global_women_2024,
    MAX(IF(report_year = 2014, gender_global_men, NULL))    AS global_men_2014,
    MAX(IF(report_year = 2024, gender_global_men, NULL))    AS global_men_2024
  FROM base
)
-- Assemble long-form output with growth rates
SELECT
  metric,
  ROUND(value_2014, 4)  AS value_2014,
  ROUND(value_2024, 4)  AS value_2024,
  ROUND((value_2024 - value_2014) / NULLIF(value_2014,0) * 100, 4) AS growth_rate_percent
FROM (
  SELECT 'Asian'            AS metric, asian_2014         AS value_2014, asian_2024         AS value_2024 FROM pivot UNION ALL
  SELECT 'Black'            AS metric, black_2014         AS value_2014, black_2024         AS value_2024 FROM pivot UNION ALL
  SELECT 'Latinx'           AS metric, latinx_2014        AS value_2014, latinx_2024        AS value_2024 FROM pivot UNION ALL
  SELECT 'Native American'  AS metric, native_2014        AS value_2014, native_2024        AS value_2024 FROM pivot UNION ALL
  SELECT 'White'            AS metric, white_2014         AS value_2014, white_2024         AS value_2024 FROM pivot UNION ALL
  SELECT 'US Women'         AS metric, us_women_2014      AS value_2014, us_women_2024      AS value_2024 FROM pivot UNION ALL
  SELECT 'US Men'           AS metric, us_men_2014        AS value_2014, us_men_2024        AS value_2024 FROM pivot UNION ALL
  SELECT 'Global Women'     AS metric, global_women_2014  AS value_2014, global_women_2024  AS value_2024 FROM pivot UNION ALL
  SELECT 'Global Men'       AS metric, global_men_2014    AS value_2014, global_men_2024    AS value_2024 FROM pivot
)
ORDER BY metric;