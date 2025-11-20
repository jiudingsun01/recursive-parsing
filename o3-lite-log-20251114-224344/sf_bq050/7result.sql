/*  New York City Citi Bike trips (2014) vs. Central Park weather
    ─────────────────────────────────────────────────────────────────────────
    Heavy geospatial work is moved to a tiny “station→ZIP” lookup so that
    individual trips only join by station-id, avoiding per-row ST_WITHIN calls.
    ───────────────────────────────────────────────────────────────────────── */

WITH
/* Central Park GSOD station(s) */
central_park AS (
    SELECT DISTINCT "usaf", "wban"
    FROM  NEW_YORK_CITIBIKE_1.NOAA_GSOD.STATIONS
    WHERE UPPER(TRIM("name")) LIKE '%CENTRAL PARK%'
      AND COALESCE("state",'NY') = 'NY'
),

/* 2014 daily weather at Central Park */
weather_2014 AS (
    SELECT
        TO_DATE("year"||'-'||LPAD("mo",2,'0')||'-'||LPAD("da",2,'0'))                   AS weather_date ,
        ("temp" - 32) * 5.0 / 9.0                                                       AS temp_c ,     -- °C
        NULLIF(TRY_TO_DOUBLE("wdsp"),999.9) * 0.514444                                  AS wind_ms ,    -- m/s
        CASE WHEN "prcp" = 99.99 THEN NULL ELSE "prcp" * 2.54 END                       AS prcp_cm       -- cm
    FROM   NEW_YORK_CITIBIKE_1.NOAA_GSOD.GSOD2014 g
    JOIN   central_park cp
           ON g."stn" = cp."usaf"
          AND g."wban" = cp."wban"
),

/* All 2014 trips with minimal columns + derived date fields */
trips_2014 AS (
    SELECT
        "tripduration" ,
        "starttime" ,
        "start_station_id" ,
        "end_station_id" ,
        TO_DATE( TO_TIMESTAMP_NTZ("starttime" / 1000000) )            AS trip_date ,
        MONTH(   TO_TIMESTAMP_NTZ("starttime" / 1000000) )            AS trip_month
    FROM   NEW_YORK_CITIBIKE_1.NEW_YORK_CITIBIKE.CITIBIKE_TRIPS
    WHERE  YEAR( TO_TIMESTAMP_NTZ("starttime" / 1000000) ) = 2014
),

/* Attach weather (calendar-day match) */
trips_wx AS (
    SELECT  t.* ,
            w.temp_c , w.wind_ms , w.prcp_cm
    FROM    trips_2014 t
    LEFT JOIN weather_2014 w
           ON t.trip_date = w.weather_date
),

/* ─────────────  Map every station-id (start OR end) to a ZIP once  ───────── */
station_coords AS (
    SELECT DISTINCT
           "start_station_id"   AS station_id ,
           "start_station_latitude"  AS lat ,
           "start_station_longitude" AS lon
    FROM   NEW_YORK_CITIBIKE_1.NEW_YORK_CITIBIKE.CITIBIKE_TRIPS
    WHERE  YEAR( TO_TIMESTAMP_NTZ("starttime" / 1000000) ) = 2014
    UNION
    SELECT DISTINCT
           "end_station_id"     AS station_id ,
           "end_station_latitude"  AS lat ,
           "end_station_longitude" AS lon
    FROM   NEW_YORK_CITIBIKE_1.NEW_YORK_CITIBIKE.CITIBIKE_TRIPS
    WHERE  YEAR( TO_TIMESTAMP_NTZ("starttime" / 1000000) ) = 2014
),

/* Only ZIP polygons around the NYC region (speeds-up spatial join) */
nyc_zips AS (
    SELECT
        TO_NUMBER("zip_code")                                    AS zip_code ,
        TO_GEOGRAPHY("zip_code_geom")                            AS geom
    FROM   NEW_YORK_CITIBIKE_1.GEO_US_BOUNDARIES.ZIP_CODES
    WHERE  "internal_point_lat" BETWEEN 40    AND 41.1
       AND "internal_point_lon" BETWEEN -74.3 AND -73.5
),

/* Spatial join: station → single ZIP (min zip in case of rare overlaps) */
station_zip AS (
    SELECT
        sc.station_id ,
        MIN(nz.zip_code) AS zip_code
    FROM   station_coords sc
    JOIN   nyc_zips     nz
           ON ST_WITHIN( ST_POINT(sc.lon, sc.lat) , nz.geom )
    GROUP  BY sc.station_id
),

/* Trips plus start/end ZIP codes (via station mapping) */
trips_zipped AS (
    SELECT
        tw.* ,
        sz_start.zip_code  AS start_zip ,
        sz_end.zip_code    AS end_zip
    FROM   trips_wx tw
    JOIN   station_zip sz_start   ON sz_start.station_id = tw."start_station_id"
    JOIN   station_zip sz_end     ON sz_end.station_id   = tw."end_station_id"
),

/* Append borough & neighborhood names */
trips_neigh AS (
    SELECT
        tz.* ,
        czs."borough"      AS start_borough ,
        czs."neighborhood" AS start_neighborhood ,
        cze."borough"      AS end_borough ,
        cze."neighborhood" AS end_neighborhood
    FROM   trips_zipped tz
    LEFT  JOIN NEW_YORK_CITIBIKE_1.CYCLISTIC.ZIP_CODES czs
           ON czs."zip" = tz.start_zip
    LEFT  JOIN NEW_YORK_CITIBIKE_1.CYCLISTIC.ZIP_CODES cze
           ON cze."zip" = tz.end_zip
    WHERE  czs."neighborhood" IS NOT NULL
       AND cze."neighborhood" IS NOT NULL
),

/* Aggregations per (start_neigh , end_neigh , month) to find busiest month */
pair_month AS (
    SELECT
        start_neighborhood ,
        end_neighborhood ,
        trip_month ,
        COUNT(*) AS trips_in_month ,
        ROW_NUMBER() OVER (PARTITION BY start_neighborhood , end_neighborhood
                           ORDER BY COUNT(*) DESC , trip_month) AS rn_best
    FROM   trips_neigh
    GROUP  BY start_neighborhood , end_neighborhood , trip_month
),

/* Aggregate final metrics per neighborhood pair */
pair_metrics AS (
    SELECT
        start_neighborhood ,
        end_neighborhood ,
        COUNT(*)                            AS total_trips ,
        ROUND( AVG("tripduration")/60 , 1 ) AS avg_trip_minutes ,
        ROUND( AVG(temp_c) , 1 )            AS avg_temp_c ,
        ROUND( AVG(wind_ms) , 1 )           AS avg_wind_ms ,
        ROUND( AVG(prcp_cm) , 1 )           AS avg_prcp_cm
    FROM   trips_neigh
    GROUP  BY start_neighborhood , end_neighborhood
)

/* ── Final output ─────────────────────────────────────────────────────────── */
SELECT
       pm.start_neighborhood ,
       pm.end_neighborhood   ,
       pm.total_trips        ,
       pm.avg_trip_minutes   ,
       pm.avg_temp_c         ,
       pm.avg_wind_ms        ,
       pm.avg_prcp_cm        ,
       pm_best.trip_month    AS busiest_month
FROM   pair_metrics pm
JOIN   pair_month   pm_best
       ON pm.start_neighborhood = pm_best.start_neighborhood
      AND pm.end_neighborhood   = pm_best.end_neighborhood
      AND pm_best.rn_best       = 1
ORDER BY pm.total_trips DESC;