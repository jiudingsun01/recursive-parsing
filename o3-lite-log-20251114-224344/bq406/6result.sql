WITH yr_values AS (
  SELECT
    MAX(CASE WHEN report_year = 2014 THEN race_asian           END) AS asian_2014,
    MAX(CASE WHEN report_year = 2024 THEN race_asian           END) AS asian_2024,
    MAX(CASE WHEN report_year = 2014 THEN race_black           END) AS black_2014,
    MAX(CASE WHEN report_year = 2024 THEN race_black           END) AS black_2024,
    MAX(CASE WHEN report_year = 2014 THEN race_hispanic_latinx END) AS latinx_2014,
    MAX(CASE WHEN report_year = 2024 THEN race_hispanic_latinx END) AS latinx_2024,
    MAX(CASE WHEN report_year = 2014 THEN race_native_american END) AS native_american_2014,
    MAX(CASE WHEN report_year = 2024 THEN race_native_american END) AS native_american_2024,
    MAX(CASE WHEN report_year = 2014 THEN race_white           END) AS white_2014,
    MAX(CASE WHEN report_year = 2024 THEN race_white           END) AS white_2024,
    MAX(CASE WHEN report_year = 2014 THEN gender_us_women      END) AS us_women_2014,
    MAX(CASE WHEN report_year = 2024 THEN gender_us_women      END) AS us_women_2024,
    MAX(CASE WHEN report_year = 2014 THEN gender_us_men        END) AS us_men_2014,
    MAX(CASE WHEN report_year = 2024 THEN gender_us_men        END) AS us_men_2024,
    MAX(CASE WHEN report_year = 2014 THEN gender_global_women  END) AS global_women_2014,
    MAX(CASE WHEN report_year = 2024 THEN gender_global_women  END) AS global_women_2024,
    MAX(CASE WHEN report_year = 2014 THEN gender_global_men    END) AS global_men_2014,
    MAX(CASE WHEN report_year = 2024 THEN gender_global_men    END) AS global_men_2024
  FROM
    `bigquery-public-data.google_dei.dar_non_intersectional_representation`
  WHERE
    workforce = 'overall'
    AND report_year IN (2014, 2024)
)
SELECT
  ROUND( (asian_2024  - asian_2014 ) / NULLIF(asian_2014 ,0), 4) AS growth_rate_asian,
  ROUND( (black_2024  - black_2014 ) / NULLIF(black_2014 ,0), 4) AS growth_rate_black,
  ROUND( (latinx_2024 - latinx_2014) / NULLIF(latinx_2014,0), 4) AS growth_rate_latinx,
  ROUND( (native_american_2024 - native_american_2014) / NULLIF(native_american_2014,0), 4) AS growth_rate_native_american,
  ROUND( (white_2024  - white_2014 ) / NULLIF(white_2014 ,0), 4) AS growth_rate_white,
  ROUND( (us_women_2024   - us_women_2014  ) / NULLIF(us_women_2014 ,0), 4) AS growth_rate_us_women,
  ROUND( (us_men_2024     - us_men_2014    ) / NULLIF(us_men_2014  ,0), 4) AS growth_rate_us_men,
  ROUND( (global_women_2024 - global_women_2014) / NULLIF(global_women_2014 ,0), 4) AS growth_rate_global_women,
  ROUND( (global_men_2024   - global_men_2014  ) / NULLIF(global_men_2014   ,0), 4) AS growth_rate_global_men
FROM yr_values;