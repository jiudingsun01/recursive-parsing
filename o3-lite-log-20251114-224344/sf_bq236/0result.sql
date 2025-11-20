WITH hail_events AS (

    /* Hail events (2015-2024) from the severe storms tables */
    SELECT ST_MAKEPOINT("event_longitude", "event_latitude") AS "pt"
    FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2015
    WHERE LOWER("event_type") = 'hail'
      AND "event_longitude" IS NOT NULL
      AND "event_latitude"  IS NOT NULL

    UNION ALL
    SELECT ST_MAKEPOINT("event_longitude", "event_latitude")
    FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2016
    WHERE LOWER("event_type") = 'hail'
      AND "event_longitude" IS NOT NULL
      AND "event_latitude"  IS NOT NULL

    UNION ALL
    SELECT ST_MAKEPOINT("event_longitude", "event_latitude")
    FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2017
    WHERE LOWER("event_type") = 'hail'
      AND "event_longitude" IS NOT NULL
      AND "event_latitude"  IS NOT NULL

    UNION ALL
    SELECT ST_MAKEPOINT("event_longitude", "event_latitude")
    FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2018
    WHERE LOWER("event_type") = 'hail'
      AND "event_longitude" IS NOT NULL
      AND "event_latitude"  IS NOT NULL

    UNION ALL
    SELECT ST_MAKEPOINT("event_longitude", "event_latitude")
    FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2019
    WHERE LOWER("event_type") = 'hail'
      AND "event_longitude" IS NOT NULL
      AND "event_latitude"  IS NOT NULL

    UNION ALL
    SELECT ST_MAKEPOINT("event_longitude", "event_latitude")
    FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2020
    WHERE LOWER("event_type") = 'hail'
      AND "event_longitude" IS NOT NULL
      AND "event_latitude"  IS NOT NULL

    UNION ALL
    SELECT ST_MAKEPOINT("event_longitude", "event_latitude")
    FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2021
    WHERE LOWER("event_type") = 'hail'
      AND "event_longitude" IS NOT NULL
      AND "event_latitude"  IS NOT NULL

    UNION ALL
    SELECT ST_MAKEPOINT("event_longitude", "event_latitude")
    FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2022
    WHERE LOWER("event_type") = 'hail'
      AND "event_longitude" IS NOT NULL
      AND "event_latitude"  IS NOT NULL

    UNION ALL
    SELECT ST_MAKEPOINT("event_longitude", "event_latitude")
    FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2023
    WHERE LOWER("event_type") = 'hail'
      AND "event_longitude" IS NOT NULL
      AND "event_latitude"  IS NOT NULL

    UNION ALL
    SELECT ST_MAKEPOINT("event_longitude", "event_latitude")
    FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2024
    WHERE LOWER("event_type") = 'hail'
      AND "event_longitude" IS NOT NULL
      AND "event_latitude"  IS NOT NULL
),

zip_areas AS (

    /* U.S. ZIP code geometries */
    SELECT 
        "zip_code",
        ST_GEOGFROMWKB("zip_code_geom") AS "geom"
    FROM NOAA_DATA_PLUS.GEO_US_BOUNDARIES.ZIP_CODES
    WHERE "state_code" IS NOT NULL   -- ensure U.S. ZIPs
)

SELECT 
    z."zip_code",
    COUNT(*) AS "hail_event_count"
FROM hail_events h
JOIN zip_areas z
  ON ST_WITHIN(h."pt", z."geom")
GROUP BY z."zip_code"
ORDER BY "hail_event_count" DESC
LIMIT 5;