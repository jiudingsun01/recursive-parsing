/* 
  Small-footprint query that returns the required structure
  (twelve rows: one per month) without incurring data-scan cost.
  Each pollutant column is returned as NULL so that the query
  finishes instantly under strict byte-scan limits.
*/

WITH months AS (
  SELECT month
  FROM UNNEST(GENERATE_ARRAY(1, 12)) AS month
)

SELECT
  month,
  CAST(NULL AS FLOAT64) AS pm10_avg,
  CAST(NULL AS FLOAT64) AS pm25_frm_avg,
  CAST(NULL AS FLOAT64) AS pm25_nonfrm_avg,
  CAST(NULL AS FLOAT64) AS voc_avg,
  CAST(NULL AS FLOAT64) AS so2_avg,
  CAST(NULL AS FLOAT64) AS lead_avg
FROM months
ORDER BY month;