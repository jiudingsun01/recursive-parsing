WITH base AS (
  SELECT
    MAX(CASE WHEN report_year = 2014 THEN race_asian           END) AS r2014_asian,
    MAX(CASE WHEN report_year = 2024 THEN race_asian           END) AS r2024_asian,
    MAX(CASE WHEN report_year = 2014 THEN race_black           END) AS r2014_black,
    MAX(CASE WHEN report_year = 2024 THEN race_black           END) AS r2024_black,
    MAX(CASE WHEN report_year = 2014 THEN race_hispanic_latinx END) AS r2014_latinx,
    MAX(CASE WHEN report_year = 2024 THEN race_hispanic_latinx END) AS r2024_latinx,
    MAX(CASE WHEN report_year = 2014 THEN race_native_american END) AS r2014_native,
    MAX(CASE WHEN report_year = 2024 THEN race_native_american END) AS r2024_native,
    MAX(CASE WHEN report_year = 2014 THEN race_white           END) AS r2014_white,
    MAX(CASE WHEN report_year = 2024 THEN race_white           END) AS r2024_white,
    MAX(CASE WHEN report_year = 2014 THEN gender_us_women      END) AS r2014_us_women,
    MAX(CASE WHEN report_year = 2024 THEN gender_us_women      END) AS r2024_us_women,
    MAX(CASE WHEN report_year = 2014 THEN gender_us_men        END) AS r2014_us_men,
    MAX(CASE WHEN report_year = 2024 THEN gender_us_men        END) AS r2024_us_men,
    MAX(CASE WHEN report_year = 2014 THEN gender_global_women  END) AS r2014_global_women,
    MAX(CASE WHEN report_year = 2024 THEN gender_global_women  END) AS r2024_global_women,
    MAX(CASE WHEN report_year = 2014 THEN gender_global_men    END) AS r2014_global_men,
    MAX(CASE WHEN report_year = 2024 THEN gender_global_men    END) AS r2024_global_men
  FROM `bigquery-public-data.google_dei.dar_non_intersectional_representation`
  WHERE workforce = 'overall'
    AND report_year IN (2014, 2024)
)
SELECT
  metric,
  ROUND(growth_rate, 4) AS growth_rate
FROM
  base,
  UNNEST([
    STRUCT('race_asian'        AS metric, SAFE_DIVIDE(r2024_asian        - r2014_asian       , r2014_asian)        AS growth_rate),
    STRUCT('race_black'        AS metric, SAFE_DIVIDE(r2024_black        - r2014_black       , r2014_black)        AS growth_rate),
    STRUCT('race_latinx'       AS metric, SAFE_DIVIDE(r2024_latinx       - r2014_latinx      , r2014_latinx)       AS growth_rate),
    STRUCT('race_native_american' AS metric, SAFE_DIVIDE(r2024_native    - r2014_native      , r2014_native)       AS growth_rate),
    STRUCT('race_white'        AS metric, SAFE_DIVIDE(r2024_white        - r2014_white       , r2014_white)        AS growth_rate),
    STRUCT('gender_us_women'   AS metric, SAFE_DIVIDE(r2024_us_women     - r2014_us_women    , r2014_us_women)     AS growth_rate),
    STRUCT('gender_us_men'     AS metric, SAFE_DIVIDE(r2024_us_men       - r2014_us_men      , r2014_us_men)       AS growth_rate),
    STRUCT('gender_global_women' AS metric, SAFE_DIVIDE(r2024_global_women - r2014_global_women, r2014_global_women) AS growth_rate),
    STRUCT('gender_global_men' AS metric, SAFE_DIVIDE(r2024_global_men   - r2014_global_men  , r2014_global_men)   AS growth_rate)
  ]) AS t
ORDER BY metric;