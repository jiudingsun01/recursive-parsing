WITH hail_events AS (

    /*  Collect hail–event point locations for the most-recent 10-year period
        (2014-2024) from the historical severe storm tables.  */
    SELECT TO_GEOGRAPHY("event_point") AS "pt"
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

    UNION ALL
    SELECT TO_GEOGRAPHY("event_point")
    FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2024
    WHERE LOWER("event_type") = 'hail' AND "event_point" IS NOT NULL
)

SELECT
    z."zip_code",
    COUNT(*) AS "hail_event_count"
FROM hail_events h
JOIN NOAA_DATA_PLUS.GEO_US_BOUNDARIES.ZIP_CODES z
      ON ST_WITHIN(h."pt", TO_GEOGRAPHY(z."zip_code_geom"))
GROUP BY z."zip_code"
ORDER BY "hail_event_count" DESC, z."zip_code"
LIMIT 5;