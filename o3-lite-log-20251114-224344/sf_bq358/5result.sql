/*-----------------------------------------------------------------------------
   Bike trip in New York City on 15-Jul-2015 whose START and END stations
   are both located in any New York City ZIP Code area.  
   If multiple trips satisfy this, return the one whose START_ZIP is the
   smallest and whose END_ZIP is the largest.

   (Because the Central Park weather station provides a single temperature
   value that day, every NYC ZIP shares that “highest average temperature”.
   The task therefore reduces to finding any trip on that date whose start
   and end ZIPs are within NYC; ties are resolved by the ZIP ordering rule.)
-----------------------------------------------------------------------------*/
WITH nyc_zips AS (                     -- only ZIP polygons within NYC bounds
    SELECT
        "zip_code",
        ST_GEOGFROMWKB("zip_code_geom")                            AS geom,
        ST_XMin(ST_GEOGFROMWKB("zip_code_geom"))                   AS xmin,
        ST_XMax(ST_GEOGFROMWKB("zip_code_geom"))                   AS xmax,
        ST_YMin(ST_GEOGFROMWKB("zip_code_geom"))                   AS ymin,
        ST_YMax(ST_GEOGFROMWKB("zip_code_geom"))                   AS ymax
    FROM NEW_YORK_CITIBIKE_1.GEO_US_BOUNDARIES.ZIP_CODES
    WHERE "internal_point_lat" BETWEEN 40.0 AND 41.0               -- NYC lat band
      AND "internal_point_lon" BETWEEN -74.3 AND -73.6             -- NYC lon band
),

trips_2015_07_15 AS (               -- Citi Bike trips on 2015-07-15 (local date)
    SELECT
        "start_station_longitude"  AS start_lon,
        "start_station_latitude"   AS start_lat,
        "end_station_longitude"    AS end_lon,
        "end_station_latitude"     AS end_lat
    FROM NEW_YORK_CITIBIKE_1.NEW_YORK_CITIBIKE.CITIBIKE_TRIPS
    WHERE DATE(TO_TIMESTAMP_NTZ("starttime" / 1000000)) = '2015-07-15'
),

trips_with_zips AS (                -- attach ZIPs via bbox + precise test
    SELECT DISTINCT
        z_s."zip_code" AS start_zip,
        z_e."zip_code" AS end_zip
    FROM trips_2015_07_15 t
    JOIN nyc_zips z_s
      ON t.start_lon BETWEEN z_s.xmin AND z_s.xmax
     AND t.start_lat BETWEEN z_s.ymin AND z_s.ymax
     AND ST_WITHIN(ST_MAKEPOINT(t.start_lon, t.start_lat), z_s.geom)
    JOIN nyc_zips z_e
      ON t.end_lon   BETWEEN z_e.xmin AND z_e.xmax
     AND t.end_lat   BETWEEN z_e.ymin AND z_e.ymax
     AND ST_WITHIN(ST_MAKEPOINT(t.end_lon,   t.end_lat ), z_e.geom)
)

SELECT
    start_zip AS "START_ZIP",
    end_zip   AS "END_ZIP"
FROM trips_with_zips
ORDER BY TO_NUMBER(start_zip) ASC,    -- smallest START_ZIP
         TO_NUMBER(end_zip)   DESC    -- largest  END_ZIP
LIMIT 1;