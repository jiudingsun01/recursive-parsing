WITH central_park_temp AS (   -- temperature for 15-Jul-2015 (WBAN 94728)
    SELECT "temp"
    FROM NEW_YORK_CITIBIKE_1.NOAA_GSOD.GSOD2015
    WHERE "wban" = '94728'
      AND "year" = '2015'
      AND "mo"   = '07'
      AND "da"   = '15'
),                      -- all NY State ZIP-code polygons
nyc_zips AS (
    SELECT 
        CAST("zip_code" AS NUMBER)                           AS zip_code,
        TO_GEOGRAPHY("zip_code_geom")                        AS geom
    FROM NEW_YORK_CITIBIKE_1.GEO_US_BOUNDARIES.ZIP_CODES
    WHERE "state_code" = 'NY'
),
trips_20150715 AS (     -- Citi Bike trips that started on 15-Jul-2015
    SELECT
        "start_station_latitude",
        "start_station_longitude",
        "end_station_latitude",
        "end_station_longitude",
        "tripduration",
        "bikeid",
        "starttime",
        "stoptime"
    FROM NEW_YORK_CITIBIKE_1.NEW_YORK_CITIBIKE.CITIBIKE_TRIPS
    WHERE DATE(TO_TIMESTAMP_LTZ("starttime" / 1000000)) = '2015-07-15'
),
trips_with_zips AS (    -- add start & end ZIP codes to each trip
    SELECT
        t.*,
        zs.zip_code AS start_zip,
        ze.zip_code AS end_zip
    FROM trips_20150715 t
    JOIN nyc_zips zs
      ON ST_WITHIN(
             ST_MAKEPOINT(t."start_station_longitude", t."start_station_latitude"),
             zs.geom
         )
    JOIN nyc_zips ze
      ON ST_WITHIN(
             ST_MAKEPOINT(t."end_station_longitude",   t."end_station_latitude"),
             ze.geom
         )
)
-- choose trip whose start ZIP is smallest and end ZIP largest
SELECT start_zip, end_zip
FROM trips_with_zips
ORDER BY start_zip ASC, end_zip DESC
LIMIT 1;