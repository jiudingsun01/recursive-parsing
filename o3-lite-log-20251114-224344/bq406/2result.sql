WITH rep AS (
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
  SELECT
    MAX(CASE WHEN report_year = 2014 THEN race_asian            END) AS asian_2014,
    MAX(CASE WHEN report_year = 2024 THEN race_asian            END) AS asian_2024,
    MAX(CASE WHEN report_year = 2014 THEN race_black            END) AS black_2014,
    MAX(CASE WHEN report_year = 2024 THEN race_black            END) AS black_2024,
    MAX(CASE WHEN report_year = 2014 THEN race_hispanic_latinx  END) AS latinx_2014,
    MAX(CASE WHEN report_year = 2024 THEN race_hispanic_latinx  END) AS latinx_2024,
    MAX(CASE WHEN report_year = 2014 THEN race_native_american  END) AS native_2014,
    MAX(CASE WHEN report_year = 2024 THEN race_native_american  END) AS native_2024,
    MAX(CASE WHEN report_year = 2014 THEN race_white            END) AS white_2014,
    MAX(CASE WHEN report_year = 2024 THEN race_white            END) AS white_2024,
    MAX(CASE WHEN report_year = 2014 THEN gender_us_women       END) AS us_women_2014,
    MAX(CASE WHEN report_year = 2024 THEN gender_us_women       END) AS us_women_2024,
    MAX(CASE WHEN report_year = 2014 THEN gender_us_men         END) AS us_men_2014,
    MAX(CASE WHEN report_year = 2024 THEN gender_us_men         END) AS us_men_2024,
    MAX(CASE WHEN report_year = 2014 THEN gender_global_women   END) AS global_women_2014,
    MAX(CASE WHEN report_year = 2024 THEN gender_global_women   END) AS global_women_2024,
    MAX(CASE WHEN report_year = 2014 THEN gender_global_men     END) AS global_men_2014,
    MAX(CASE WHEN report_year = 2024 THEN gender_global_men     END) AS global_men_2024
  FROM rep
),
growth AS (
  SELECT
    ROUND(100 * (asian_2024  - asian_2014 ) / asian_2014 , 4) AS asian_growth_pct,
    ROUND(100 * (black_2024  - black_2014 ) / black_2014 , 4) AS black_growth_pct,
    ROUND(100 * (latinx_2024 - latinx_2014) / latinx_2014, 4) AS latinx_growth_pct,
    ROUND(100 * (native_2024 - native_2014) / native_2014, 4) AS native_american_growth_pct,
    ROUND(100 * (white_2024  - white_2014 ) / white_2014 , 4) AS white_growth_pct,
    ROUND(100 * (us_women_2024  - us_women_2014 ) / us_women_2014 , 4) AS us_women_growth_pct,
    ROUND(100 * (us_men_2024   - us_men_2014  ) / us_men_2014  , 4) AS us_men_growth_pct,
    ROUND(100 * (global_women_2024 - global_women_2014) / global_women_2014 , 4) AS global_women_growth_pct,
    ROUND(100 * (global_men_2024   - global_men_2014)  / global_men_2014  , 4) AS global_men_growth_pct
  FROM pivot
)
SELECT 'Asian'            AS metric, asian_growth_pct            AS growth_rate_percent FROM growth UNION ALL
SELECT 'Black',             black_growth_pct                     FROM growth UNION ALL
SELECT 'Latinx',            latinx_growth_pct                    FROM growth UNION ALL
SELECT 'Native American',   native_american_growth_pct           FROM growth UNION ALL
SELECT 'White',             white_growth_pct                     FROM growth UNION ALL
SELECT 'US Women',          us_women_growth_pct                  FROM growth UNION ALL
SELECT 'US Men',            us_men_growth_pct                    FROM growth UNION ALL
SELECT 'Global Women',      global_women_growth_pct              FROM growth UNION ALL
SELECT 'Global Men',        global_men_growth_pct                FROM growth;