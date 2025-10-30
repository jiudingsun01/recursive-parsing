WITH all_events AS (
  SELECT 1980 AS year, state
  FROM `bigquery-public-data.noaa_historic_severe_storms.storms_1980`
  UNION ALL
  SELECT 1981 AS year, state
  FROM `bigquery-public-data.noaa_historic_severe_storms.storms_1981`
  UNION ALL
  SELECT 1982 AS year, state
  FROM `bigquery-public-data.noaa_historic_severe_storms.storms_1982`
  UNION ALL
  SELECT 1983 AS year, state
  FROM `bigquery-public-data.noaa_historic_severe_storms.storms_1983`
  UNION ALL
  SELECT 1984 AS year, state
  FROM `bigquery-public-data.noaa_historic_severe_storms.storms_1984`
  UNION ALL
  SELECT 1985 AS year, state
  FROM `bigquery-public-data.noaa_historic_severe_storms.storms_1985`
  UNION ALL
  SELECT 1986 AS year, state
  FROM `bigquery-public-data.noaa_historic_severe_storms.storms_1986`
  UNION ALL
  SELECT 1987 AS year, state
  FROM `bigquery-public-data.noaa_historic_severe_storms.storms_1987`
  UNION ALL
  SELECT 1988 AS year, state
  FROM `bigquery-public-data.noaa_historic_severe_storms.storms_1988`
  UNION ALL
  SELECT 1989 AS year, state
  FROM `bigquery-public-data.noaa_historic_severe_storms.storms_1989`
  UNION ALL
  SELECT 1990 AS year, state
  FROM `bigquery-public-data.noaa_historic_severe_storms.storms_1990`
  UNION ALL
  SELECT 1991 AS year, state
  FROM `bigquery-public-data.noaa_historic_severe_storms.storms_1991`
  UNION ALL
  SELECT 1992 AS year, state
  FROM `bigquery-public-data.noaa_historic_severe_storms.storms_1992`
  UNION ALL
  SELECT 1993 AS year, state
  FROM `bigquery-public-data.noaa_historic_severe_storms.storms_1993`
  UNION ALL
  SELECT 1994 AS year, state
  FROM `bigquery-public-data.noaa_historic_severe_storms.storms_1994`
  UNION ALL
  SELECT 1995 AS year, state
  FROM `bigquery-public-data.noaa_historic_severe_storms.storms_1995`
),
events_per_state AS (
  SELECT
    year,
    state,
    COUNT(*) AS event_count
  FROM all_events
  GROUP BY year, state
)
SELECT
  year,
  state AS state_abbreviation,
  event_count
FROM (
  SELECT
    year,
    state,
    event_count,
    ROW_NUMBER() OVER (PARTITION BY year ORDER BY event_count DESC) AS rn
  FROM events_per_state
)
WHERE rn <= 1000
ORDER BY year, event_count DESC, state_abbreviation