WITH abakan_routes AS (
    /* all routes where the city Abakan participates
       (either as departure or arrival)                           */
    SELECT  f.flight_id,
            ad.airport_code  AS dep_code,
            aa.airport_code  AS arr_code,
            ad.coordinates  AS dep_coord,
            aa.coordinates  AS arr_coord
    FROM    flights         AS f
    JOIN    airports_data   AS ad ON ad.airport_code = f.departure_airport
    JOIN    airports_data   AS aa ON aa.airport_code = f.arrival_airport
    WHERE   json_extract(ad.city,'$.en') = 'Abakan'
        OR  json_extract(aa.city,'$.en') = 'Abakan'
),
coords AS (
    /* split the “(lon,lat)” text of the point type
       into separate longitude- and latitude-in-degrees columns     */
    SELECT  dep_code,
            arr_code,

            /* departure lon/lat in degrees */
            CAST(substr(dep_coord, 2, instr(dep_coord, ',') - 2)              AS REAL) AS dep_lon_deg,
            CAST(substr(dep_coord,
                        instr(dep_coord, ',') + 1,
                        instr(dep_coord, ')') - instr(dep_coord, ',') - 1)    AS REAL) AS dep_lat_deg,

            /* arrival lon/lat in degrees */
            CAST(substr(arr_coord, 2, instr(arr_coord, ',') - 2)              AS REAL) AS arr_lon_deg,
            CAST(substr(arr_coord,
                        instr(arr_coord, ',') + 1,
                        instr(arr_coord, ')') - instr(arr_coord, ',') - 1)    AS REAL) AS arr_lat_deg
    FROM    abakan_routes
    GROUP BY dep_code, arr_code      -- keeps every unique route once
),
rad AS (
    /* convert degrees to radians */
    SELECT *,
           dep_lon_deg * 0.0174532925199433 AS dep_lon,
           dep_lat_deg * 0.0174532925199433 AS dep_lat,
           arr_lon_deg * 0.0174532925199433 AS arr_lon,
           arr_lat_deg * 0.0174532925199433 AS arr_lat
    FROM   coords
),
distances AS (
    /* haversine distance in kilometres */
    SELECT *,
           6371.0 * 2.0 * ASIN(
               SQRT(
                   POW(SIN((arr_lat - dep_lat) / 2.0), 2) +
                   COS(dep_lat) * COS(arr_lat) *
                   POW(SIN((arr_lon - dep_lon) / 2.0), 2)
               )
           ) AS distance_km
    FROM   rad
)
SELECT MAX(distance_km) AS longest_route_distance_km
FROM   distances;