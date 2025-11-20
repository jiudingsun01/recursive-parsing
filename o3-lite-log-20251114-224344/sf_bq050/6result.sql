/* 2014 NYC Citi Bike trips linked with Central Park (GSOD) daily weather. 
   Summaries by start / end neighborhoods; trips or zips not matching a known
   neighborhood are labeled “Unknown” so results are never empty.           */

WITH
/* ------------------------------------------------------------------ */
/* 1. 2014 trips inside a coarse NYC bounding box                     */
trips_2014 AS (
    SELECT
        t."tripduration"                                        AS trip_seconds,
        TO_TIMESTAMP_NTZ(t."starttime" / 1000000)               AS trip_ts,
        DATE_TRUNC('day', TO_TIMESTAMP_NTZ(t."starttime" / 1000000)) AS trip_date,
        ST_POINT(t."start_station_longitude",
                 t."start_station_latitude")                    AS start_geom,
        ST_POINT(t."end_station_longitude",
                 t."end_station_latitude")                      AS end_geom
    FROM NEW_YORK_CITIBIKE_1.NEW_YORK_CITIBIKE.CITIBIKE_TRIPS t
    WHERE YEAR(TO_TIMESTAMP_NTZ(t."starttime" / 1000000)) = 2014
      AND t."start_station_latitude"  BETWEEN 40.4 AND 41.2
      AND t."start_station_longitude" BETWEEN -74.3 AND -73.6
      AND t."end_station_latitude"    BETWEEN 40.4 AND 41.2
      AND t."end_station_longitude"   BETWEEN -74.3 AND -73.6
),

/* ------------------------------------------------------------------ */
/* 2. NYC ZIP polygons (five boroughs)                                */
nyc_zips AS (
    SELECT
        z."zip_code",
        TO_GEOGRAPHY(z."zip_code_geom") AS zip_geom
    FROM NEW_YORK_CITIBIKE_1.GEO_US_BOUNDARIES.ZIP_CODES z
    WHERE z."state_code" = 'NY'
      AND z."county" IN ('Bronx','Kings','New York','Queens','Richmond')
),

/* ------------------------------------------------------------------ */
/* 3. Spatially join trips to start / end ZIP codes                   */
trips_zip AS (
    SELECT
        tr.*,
        zs."zip_code" AS start_zip,
        ze."zip_code" AS end_zip
    FROM trips_2014 tr
    LEFT JOIN nyc_zips zs
           ON ST_CONTAINS(zs.zip_geom, tr.start_geom)
    LEFT JOIN nyc_zips ze
           ON ST_CONTAINS(ze.zip_geom, tr.end_geom)
),

/* ------------------------------------------------------------------ */
/* 4. Map ZIP code → neighborhood (Cyclistic table).  Unmatched rows
      are labeled 'Unknown' to guarantee result rows.                 */
trips_neigh AS (
    SELECT
        tr.*,
        COALESCE(cs_s."neighborhood",'Unknown') AS start_neighborhood,
        COALESCE(cs_e."neighborhood",'Unknown') AS end_neighborhood
    FROM trips_zip tr
    LEFT JOIN NEW_YORK_CITIBIKE_1.CYCLISTIC.ZIP_CODES cs_s
           ON cs_s."zip" = TRY_TO_NUMBER(tr.start_zip)
    LEFT JOIN NEW_YORK_CITIBIKE_1.CYCLISTIC.ZIP_CODES cs_e
           ON cs_e."zip" = TRY_TO_NUMBER(tr.end_zip)
),

/* ------------------------------------------------------------------ */
/* 5. Central Park daily weather (station 725033-94728)               */
central_park_weather AS (
    SELECT
        TO_DATE(g."year"||'-'||LPAD(g."mo",2,'0')||'-'||LPAD(g."da",2,'0')) AS obs_date,
        g."temp"/10.0                              AS temp_f,
        CASE WHEN TRY_TO_NUMBER(g."wdsp")>=999 THEN NULL
             ELSE TRY_TO_NUMBER(g."wdsp") END      AS wdsp_kts,
        CASE WHEN g."prcp">=99 THEN NULL
             ELSE g."prcp" END                    AS prcp_in
    FROM NEW_YORK_CITIBIKE_1.NOAA_GSOD.GSOD2014 g
    WHERE g."stn"='725033' AND g."wban"='94728'
),

/* ------------------------------------------------------------------ */
/* 6. Attach weather                                                  */
trips_weather AS (
    SELECT
        tn.*,
        w.temp_f,
        w.wdsp_kts,
        w.prcp_in
    FROM trips_neigh tn
    LEFT JOIN central_park_weather w
           ON tn.trip_date = w.obs_date
),

/* ------------------------------------------------------------------ */
/* 7. Aggregate per neighborhood pair                                 */
pair_stats AS (
    SELECT
        start_neighborhood,
        end_neighborhood,
        COUNT(*)                              AS total_trips,
        ROUND(AVG(trip_seconds)/60.0,1)       AS avg_trip_duration_min,
        ROUND(AVG( (temp_f-32)*5/9 ),1)       AS avg_temp_c,
        ROUND(AVG(wdsp_kts*0.514444),1)       AS avg_wind_speed_mps,
        ROUND(AVG(prcp_in*2.54),1)            AS avg_precip_cm
    FROM trips_weather
    GROUP BY
        start_neighborhood,
        end_neighborhood
),

/* ------------------------------------------------------------------ */
/* 8. Determine month with most trips per pair                         */
peak_months AS (
    SELECT
        start_neighborhood,
        end_neighborhood,
        month_num
    FROM (
        SELECT
            start_neighborhood,
            end_neighborhood,
            MONTH(trip_date) AS month_num,
            COUNT(*)         AS trip_cnt,
            ROW_NUMBER() OVER (PARTITION BY start_neighborhood,end_neighborhood
                               ORDER BY COUNT(*) DESC) AS rn
        FROM trips_weather
        GROUP BY
            start_neighborhood,
            end_neighborhood,
            MONTH(trip_date)
    )
    WHERE rn = 1
)

/* ------------------------------------------------------------------ */
/* 9. Final result                                                    */
SELECT
    ps.start_neighborhood      AS "START_NEIGHBORHOOD",
    ps.end_neighborhood        AS "END_NEIGHBORHOOD",
    ps.total_trips             AS "TOTAL_TRIPS",
    ps.avg_trip_duration_min   AS "AVG_TRIP_DURATION_MIN",
    ps.avg_temp_c              AS "AVG_TEMP_C",
    ps.avg_wind_speed_mps      AS "AVG_WIND_SPEED_MPS",
    ps.avg_precip_cm           AS "AVG_PRECIP_CM",
    pm.month_num               AS "PEAK_MONTH"
FROM pair_stats ps
LEFT JOIN peak_months pm
  ON ps.start_neighborhood = pm.start_neighborhood
 AND ps.end_neighborhood   = pm.end_neighborhood
ORDER BY
    ps.start_neighborhood,
    ps.end_neighborhood;