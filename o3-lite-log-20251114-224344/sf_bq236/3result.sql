WITH hail_events AS (

    /* 1. Gather hail‐type storm events from the most recent 10 years
          (using event_begin_time which is stored in micro-seconds since the epoch) */
    SELECT
        TO_GEOGRAPHY("event_point")               AS event_geom ,
        TO_TIMESTAMP_LTZ("event_begin_time"/1e6)  AS event_ts
    FROM (

        /* --- Union all yearly STORMS tables for 2014-2024 --- */
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2014" UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2015" UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2016" UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2017" UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2018" UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2019" UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2020" UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2021" UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2022" UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2023" UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS."STORMS_2024"
    ) AS storms
    WHERE LOWER(storms."event_type") = 'hail'                         -- hail events only
      AND storms."event_point" IS NOT NULL                            -- must have geometry
      AND TO_TIMESTAMP_LTZ(storms."event_begin_time"/1e6)            -- convert µs to TIMESTAMP
          >= DATEADD(year, -10, CURRENT_DATE())                       -- last 10 years
)

SELECT
      z."zip_code"                         AS zip_code ,
      COUNT(*)                             AS hail_event_count
FROM hail_events       AS e
JOIN NOAA_DATA_PLUS.GEO_US_BOUNDARIES."ZIP_CODES"  AS z
  ON ST_WITHIN(e.event_geom , TO_GEOGRAPHY(z."zip_code_geom"))
GROUP BY z."zip_code"
ORDER BY hail_event_count DESC
LIMIT 5;