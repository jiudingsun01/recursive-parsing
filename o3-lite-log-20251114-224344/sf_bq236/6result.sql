WITH hail_events AS (

    /*  Gather hail events (2014-2023) with valid lat/lon  */
    SELECT  "event_latitude"  ::FLOAT AS lat ,
            "event_longitude" ::FLOAT AS lon
    FROM    NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2014
    WHERE   LOWER("event_type") = 'hail'
            AND "event_latitude"  IS NOT NULL
            AND "event_longitude" IS NOT NULL

    UNION ALL  SELECT "event_latitude"::FLOAT , "event_longitude"::FLOAT
    FROM   NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2015
    WHERE  LOWER("event_type") = 'hail'
           AND "event_latitude" IS NOT NULL
           AND "event_longitude" IS NOT NULL

    UNION ALL  SELECT "event_latitude"::FLOAT , "event_longitude"::FLOAT
    FROM   NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2016
    WHERE  LOWER("event_type") = 'hail'
           AND "event_latitude" IS NOT NULL
           AND "event_longitude" IS NOT NULL

    UNION ALL  SELECT "event_latitude"::FLOAT , "event_longitude"::FLOAT
    FROM   NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2017
    WHERE  LOWER("event_type") = 'hail'
           AND "event_latitude" IS NOT NULL
           AND "event_longitude" IS NOT NULL

    UNION ALL  SELECT "event_latitude"::FLOAT , "event_longitude"::FLOAT
    FROM   NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2018
    WHERE  LOWER("event_type") = 'hail'
           AND "event_latitude" IS NOT NULL
           AND "event_longitude" IS NOT NULL

    UNION ALL  SELECT "event_latitude"::FLOAT , "event_longitude"::FLOAT
    FROM   NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2019
    WHERE  LOWER("event_type") = 'hail'
           AND "event_latitude" IS NOT NULL
           AND "event_longitude" IS NOT NULL

    UNION ALL  SELECT "event_latitude"::FLOAT , "event_longitude"::FLOAT
    FROM   NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2020
    WHERE  LOWER("event_type") = 'hail'
           AND "event_latitude" IS NOT NULL
           AND "event_longitude" IS NOT NULL

    UNION ALL  SELECT "event_latitude"::FLOAT , "event_longitude"::FLOAT
    FROM   NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2021
    WHERE  LOWER("event_type") = 'hail'
           AND "event_latitude" IS NOT NULL
           AND "event_longitude" IS NOT NULL

    UNION ALL  SELECT "event_latitude"::FLOAT , "event_longitude"::FLOAT
    FROM   NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2022
    WHERE  LOWER("event_type") = 'hail'
           AND "event_latitude" IS NOT NULL
           AND "event_longitude" IS NOT NULL

    UNION ALL  SELECT "event_latitude"::FLOAT , "event_longitude"::FLOAT
    FROM   NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2023
    WHERE  LOWER("event_type") = 'hail'
           AND "event_latitude" IS NOT NULL
           AND "event_longitude" IS NOT NULL
),

event_points AS (
    SELECT DISTINCT
           ST_POINT(lon, lat) AS geom,
           lat,
           lon
    FROM   hail_events
)

SELECT
       z."zip_code"                      AS "zip_code",
       COUNT(*)                          AS "hail_event_count"
FROM   event_points  e
JOIN   NOAA_DATA_PLUS.GEO_US_BOUNDARIES.ZIP_CODES z
       /* preliminary bounding-box filter to limit polygons checked */
       ON ABS(e.lat - z."internal_point_lat")  < 1.0
      AND ABS(e.lon - z."internal_point_lon")  < 1.0
      AND ST_WITHIN(
              e.geom ,
              TO_GEOGRAPHY( z."zip_code_geom" )
          )
GROUP  BY z."zip_code"
ORDER  BY "hail_event_count" DESC
LIMIT 5;