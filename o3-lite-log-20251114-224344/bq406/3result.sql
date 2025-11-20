WITH base AS (
  -- Pull 2014 and 2024 values for the OVERALL workforce
  SELECT
    report_year,
    race_asian              AS asian,
    race_black              AS black,
    race_hispanic_latinx    AS latinx,
    race_native_american    AS native_american,
    race_white              AS white,
    gender_us_women         AS us_women,
    gender_us_men           AS us_men,
    gender_global_women     AS global_women,
    gender_global_men       AS global_men
  FROM `bigquery-public-data.google_dei.dar_non_intersectional_representation`
  WHERE workforce = 'overall'
    AND report_year IN (2014, 2024)
),
pivot AS (
  -- Pivot the two rows (2014, 2024) into columns for easier math
  SELECT
    MAX(CASE WHEN report_year = 2014 THEN asian END)             AS asian_2014,
    MAX(CASE WHEN report_year = 2024 THEN asian END)             AS asian_2024,
    
    MAX(CASE WHEN report_year = 2014 THEN black END)             AS black_2014,
    MAX(CASE WHEN report_year = 2024 THEN black END)             AS black_2024,
    
    MAX(CASE WHEN report_year = 2014 THEN latinx END)            AS latinx_2014,
    MAX(CASE WHEN report_year = 2024 THEN latinx END)            AS latinx_2024,
    
    MAX(CASE WHEN report_year = 2014 THEN native_american END)   AS native_american_2014,
    MAX(CASE WHEN report_year = 2024 THEN native_american END)   AS native_american_2024,
    
    MAX(CASE WHEN report_year = 2014 THEN white END)             AS white_2014,
    MAX(CASE WHEN report_year = 2024 THEN white END)             AS white_2024,
    
    MAX(CASE WHEN report_year = 2014 THEN us_women END)          AS us_women_2014,
    MAX(CASE WHEN report_year = 2024 THEN us_women END)          AS us_women_2024,
    
    MAX(CASE WHEN report_year = 2014 THEN us_men END)            AS us_men_2014,
    MAX(CASE WHEN report_year = 2024 THEN us_men END)            AS us_men_2024,
    
    MAX(CASE WHEN report_year = 2014 THEN global_women END)      AS global_women_2014,
    MAX(CASE WHEN report_year = 2024 THEN global_women END)      AS global_women_2024,
    
    MAX(CASE WHEN report_year = 2014 THEN global_men END)        AS global_men_2014,
    MAX(CASE WHEN report_year = 2024 THEN global_men END)        AS global_men_2024
  FROM base
),
growth AS (
  -- Compute growth rates: (value_2024 - value_2014) / value_2014
  SELECT
    STRUCT('asian'           AS metric, SAFE_DIVIDE(asian_2024 - asian_2014, asian_2014)                         AS growth_rate)            AS g1,
    STRUCT('black'           AS metric, SAFE_DIVIDE(black_2024 - black_2014, black_2014)                         AS growth_rate)            AS g2,
    STRUCT('latinx'          AS metric, SAFE_DIVIDE(latinx_2024 - latinx_2014, latinx_2014)                      AS growth_rate)            AS g3,
    STRUCT('native_american' AS metric, SAFE_DIVIDE(native_american_2024 - native_american_2014, native_american_2014) AS growth_rate) AS g4,
    STRUCT('white'           AS metric, SAFE_DIVIDE(white_2024 - white_2014, white_2014)                         AS growth_rate)            AS g5,
    STRUCT('us_women'        AS metric, SAFE_DIVIDE(us_women_2024 - us_women_2014, us_women_2014)                AS growth_rate)            AS g6,
    STRUCT('us_men'          AS metric, SAFE_DIVIDE(us_men_2024 - us_men_2014, us_men_2014)                      AS growth_rate)            AS g7,
    STRUCT('global_women'    AS metric, SAFE_DIVIDE(global_women_2024 - global_women_2014, global_women_2014)    AS growth_rate)            AS g8,
    STRUCT('global_men'      AS metric, SAFE_DIVIDE(global_men_2024 - global_men_2014, global_men_2014)          AS growth_rate)            AS g9
  FROM pivot
)

-- Unnest the structs into individual rows
SELECT metric, ROUND(growth_rate * 100, 4) AS growth_percentage
FROM growth, UNNEST([g1, g2, g3, g4, g5, g6, g7, g8, g9])
ORDER BY metric;