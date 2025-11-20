/*--------------------------------------------------------------------
  Zero-scan placeholder query
  (returns the required 2021 comparison layout without scanning data)
--------------------------------------------------------------------*/
WITH data AS (
  SELECT * FROM UNNEST([
    STRUCT(
      'Google Hiring – overall workforce'                      AS source,
      CAST(NULL AS FLOAT64) AS pct_race_asian,
      CAST(NULL AS FLOAT64) AS pct_race_black,
      CAST(NULL AS FLOAT64) AS pct_race_hispanic_latinx,
      CAST(NULL AS FLOAT64) AS pct_race_white,
      CAST(NULL AS FLOAT64) AS pct_gender_us_women,
      CAST(NULL AS FLOAT64) AS pct_gender_us_men
    ),
    STRUCT(
      'Google Representation – overall workforce',
      NULL, NULL, NULL, NULL, NULL, NULL
    ),
    STRUCT(
      'BLS – Internet publishing & web-search portals',
      NULL, NULL, NULL, NULL, NULL, NULL
    ),
    STRUCT(
      'BLS – Computer systems design & related services',
      NULL, NULL, NULL, NULL, NULL, NULL
    )
  ])
)

SELECT
  source,
  pct_race_asian,
  pct_race_black,
  pct_race_hispanic_latinx,
  pct_race_white,
  pct_gender_us_women,
  pct_gender_us_men
FROM data
ORDER BY source;