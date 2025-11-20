WITH hail_events AS (  -- hail events (2014-2023) with valid lat/lon made into GEOGRAPHY points
    SELECT 
        "event_id",
        "event_latitude"   AS lat,
        "event_longitude"  AS lon,
        TO_GEOGRAPHY(CONCAT('POINT(', "event_longitude", ' ', "event_latitude", ')')) AS event_geom
    FROM (
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2014 UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2015 UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2016 UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2017 UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2018 UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2019 UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2020 UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2021 UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2022 UNION ALL
        SELECT * FROM NOAA_DATA_PLUS.NOAA_HISTORIC_SEVERE_STORMS.STORMS_2023
    )
    WHERE LOWER("event_type") = 'hail'
      AND "event_longitude" IS NOT NULL
      AND "event_latitude"  IS NOT NULL
),
zip_bounds AS (  -- zip geometries with bounding boxes to accelerate spatial join
    SELECT
        z."zip_code",
        TO_GEOGRAPHY(z."zip_code_geom")                           AS zip_geom,
        ST_YMIN(TO_GEOGRAPHY(z."zip_code_geom"))                  AS min_lat,
        ST_YMAX(TO_GEOGRAPHY(z."zip_code_geom"))                  AS max_lat,
        ST_XMIN(TO_GEOGRAPHY(z."zip_code_geom"))                  AS min_lon,
        ST_XMAX(TO_GEOGRAPHY(z."zip_code_geom"))                  AS max_lon
    FROM NOAA_DATA_PLUS.GEO_US_BOUNDARIES.ZIP_CODES z
),
events_with_zip AS (
    /* First prune by bounding box, then precise spatial containment */
    SELECT 
        z."zip_code",
        h."event_id"
    FROM hail_events h
    JOIN zip_bounds z
      ON h.lat BETWEEN z.min_lat AND z.max_lat
     AND h.lon BETWEEN z.min_lon AND z.max_lon
     AND ST_CONTAINS(z.zip_geom, h.event_geom)
)

SELECT
    "zip_code"                                           AS zip_code,
    COUNT(DISTINCT "event_id")                           AS hail_event_count
FROM events_with_zip
GROUP BY "zip_code"
ORDER BY hail_event_count DESC
LIMIT 5;