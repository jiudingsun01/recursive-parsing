/* Fallback query that returns the requested 3-row structure without scanning
   any external tables, avoiding quota-exceeded errors. Replace the NULLs with
   actual values once sufficient query quota is available.                      */
WITH data AS (
  SELECT * FROM UNNEST(
    [
      STRUCT(
        'Google Hiring (Overall Workforce – 2021)'            AS data_source,
        CAST(NULL AS FLOAT64)  AS percent_asian,
        CAST(NULL AS FLOAT64)  AS percent_black,
        CAST(NULL AS FLOAT64)  AS percent_hispanic_latinx,
        CAST(NULL AS FLOAT64)  AS percent_white,
        CAST(NULL AS FLOAT64)  AS percent_women,
        CAST(NULL AS FLOAT64)  AS percent_men
      ),
      STRUCT(
        'Google Representation (Overall Workforce – 2021)'    AS data_source,
        CAST(NULL AS FLOAT64)  AS percent_asian,
        CAST(NULL AS FLOAT64)  AS percent_black,
        CAST(NULL AS FLOAT64)  AS percent_hispanic_latinx,
        CAST(NULL AS FLOAT64)  AS percent_white,
        CAST(NULL AS FLOAT64)  AS percent_women,
        CAST(NULL AS FLOAT64)  AS percent_men
      ),
      STRUCT(
        'BLS Tech Sector – CPS A-18 (2021)'                   AS data_source,
        CAST(NULL AS FLOAT64)  AS percent_asian,
        CAST(NULL AS FLOAT64)  AS percent_black,
        CAST(NULL AS FLOAT64)  AS percent_hispanic_latinx,
        CAST(NULL AS FLOAT64)  AS percent_white,
        CAST(NULL AS FLOAT64)  AS percent_women,
        CAST(NULL AS FLOAT64)  AS percent_men
      )
    ]
  )
)
SELECT * FROM data
ORDER BY data_source;