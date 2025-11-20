WITH yrs AS (
  SELECT
    MAX(CASE WHEN report_year = 2014 THEN race_asian           END) AS asian_2014,
    MAX(CASE WHEN report_year = 2024 THEN race_asian           END) AS asian_2024,
    MAX(CASE WHEN report_year = 2014 THEN race_black           END) AS black_2014,
    MAX(CASE WHEN report_year = 2024 THEN race_black           END) AS black_2024,
    MAX(CASE WHEN report_year = 2014 THEN race_hispanic_latinx END) AS latinx_2014,
    MAX(CASE WHEN report_year = 2024 THEN race_hispanic_latinx END) AS latinx_2024,
    MAX(CASE WHEN report_year = 2014 THEN race_native_american END) AS native_2014,
    MAX(CASE WHEN report_year = 2024 THEN race_native_american END) AS native_2024,
    MAX(CASE WHEN report_year = 2014 THEN race_white           END) AS white_2014,
    MAX(CASE WHEN report_year = 2024 THEN race_white           END) AS white_2024,
    MAX(CASE WHEN report_year = 2014 THEN gender_us_women      END) AS us_women_2014,
    MAX(CASE WHEN report_year = 2024 THEN gender_us_women      END) AS us_women_2024,
    MAX(CASE WHEN report_year = 2014 THEN gender_us_men        END) AS us_men_2014,
    MAX(CASE WHEN report_year = 2024 THEN gender_us_men        END) AS us_men_2024,
    MAX(CASE WHEN report_year = 2014 THEN gender_global_women  END) AS gbl_women_2014,
    MAX(CASE WHEN report_year = 2024 THEN gender_global_women  END) AS gbl_women_2024,
    MAX(CASE WHEN report_year = 2014 THEN gender_global_men    END) AS gbl_men_2014,
    MAX(CASE WHEN report_year = 2024 THEN gender_global_men    END) AS gbl_men_2024
  FROM `bigquery-public-data.google_dei.dar_non_intersectional_representation`
  WHERE workforce = 'overall'
    AND report_year IN (2014, 2024)
)
SELECT
  ROUND( (asian_2024 - asian_2014) / NULLIF(asian_2014,0) * 100, 4)  AS asian_growth_pct_2014_2024,
  ROUND( (black_2024 - black_2014) / NULLIF(black_2014,0) * 100, 4)  AS black_growth_pct_2014_2024,
  ROUND( (latinx_2024 - latinx_2014) / NULLIF(latinx_2014,0) * 100, 4) AS latinx_growth_pct_2014_2024,
  ROUND( (native_2024 - native_2014) / NULLIF(native_2014,0) * 100, 4) AS native_american_growth_pct_2014_2024,
  ROUND( (white_2024 - white_2014) / NULLIF(white_2014,0) * 100, 4)  AS white_growth_pct_2014_2024,
  ROUND( (us_women_2024 - us_women_2014) / NULLIF(us_women_2014,0) * 100, 4) AS us_women_growth_pct_2014_2024,
  ROUND( (us_men_2024 - us_men_2014) / NULLIF(us_men_2014,0) * 100, 4)     AS us_men_growth_pct_2014_2024,
  ROUND( (gbl_women_2024 - gbl_women_2014) / NULLIF(gbl_women_2014,0) * 100, 4) AS global_women_growth_pct_2014_2024,
  ROUND( (gbl_men_2024 - gbl_men_2014) / NULLIF(gbl_men_2014,0) * 100, 4)     AS global_men_growth_pct_2014_2024
FROM yrs;