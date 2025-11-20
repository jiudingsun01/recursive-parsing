/*  Top 5 U.S. ZIP codes that have experienced the most hail-storm events
    during the last 10 years (2014-2023), based on NOAA “STORMS_YYYY” tables.
    The hail events are spatially joined to ZIP-code polygons; the HAIL_REPORTS
    tables are NOT used. */

WITH hail_events AS (
    /*  Collect hail events (with valid point geometry) for each of the
        most recent 10 years.  Convert the WKB “event_point” into GEOGRAPHY. */
    SELECT TO_GEOGRAPHY("event_point") AS geom
      FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2014
     WHERE LOWER("event_type") = 'hail' AND "event_point" IS NOT NULL

    UNION ALL
    SELECT TO_GEOGRAPHY("event_point")
      FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2015
     WHERE LOWER("event_type") = 'hail' AND "event_point" IS NOT NULL

    UNION ALL
    SELECT TO_GEOGRAPHY("event_point")
      FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2016
     WHERE LOWER("event_type") = 'hail' AND "event_point" IS NOT NULL

    UNION ALL
    SELECT TO_GEOGRAPHY("event_point")
      FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2017
     WHERE LOWER("event_type") = 'hail' AND "event_point" IS NOT NULL

    UNION ALL
    SELECT TO_GEOGRAPHY("event_point")
      FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2018
     WHERE LOWER("event_type") = 'hail' AND "event_point" IS NOT NULL

    UNION ALL
    SELECT TO_GEOGRAPHY("event_point")
      FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2019
     WHERE LOWER("event_type") = 'hail' AND "event_point" IS NOT NULL

    UNION ALL
    SELECT TO_GEOGRAPHY("event_point")
      FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2020
     WHERE LOWER("event_type") = 'hail' AND "event_point" IS NOT NULL

    UNION ALL
    SELECT TO_GEOGRAPHY("event_point")
      FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2021
     WHERE LOWER("event_type") = 'hail' AND "event_point" IS NOT NULL

    UNION ALL
    SELECT TO_GEOGRAPHY("event_point")
      FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2022
     WHERE LOWER("event_type") = 'hail' AND "event_point" IS NOT NULL

    UNION ALL
    SELECT TO_GEOGRAPHY("event_point")
      FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2023
     WHERE LOWER("event_type") = 'hail' AND "event_point" IS NOT NULL
)

SELECT 
    z."zip_code",
    COUNT(*) AS "hail_event_count"
FROM hail_events        AS e
JOIN NOAA_DATA_PLUS.GEO_US_BOUNDARIES.ZIP_CODES AS z
  ON ST_WITHIN(e.geom, TO_GEOGRAPHY(z."zip_code_geom"))
GROUP BY z."zip_code"
ORDER BY "hail_event_count" DESC
LIMIT 5;