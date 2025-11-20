WITH abakan_airports AS (
    /* 1.  Abakan airport code(s)                                                    */
    SELECT airport_code
    FROM airports_data
    WHERE json_extract(city,'$.en') = 'Abakan'
),
flts AS (
    /* 2.  Every flight where Abakan is departure or arrival                         */
    SELECT  f.flight_id,
            f.departure_airport,
            f.arrival_airport,
            REPLACE(REPLACE(ad_dep.coordinates,'(',''),')','') AS dep_coord,
            REPLACE(REPLACE(ad_arr.coordinates,'(',''),')','') AS arr_coord
    FROM    flights            AS f
    JOIN    abakan_airports    AS a
           ON (f.departure_airport = a.airport_code
            OR f.arrival_airport   = a.airport_code)
    JOIN    airports_data      AS ad_dep ON ad_dep.airport_code = f.departure_airport
    JOIN    airports_data      AS ad_arr ON ad_arr.airport_code = f.arrival_airport
),
coords AS (
    /* 3.  Split the (lon,lat) pairs into numeric columns                           */
    SELECT  flight_id,
            CAST(substr(dep_coord,1,instr(dep_coord,',')-1) AS REAL)                  AS dep_lon,
            CAST(substr(dep_coord,instr(dep_coord,',')+1)  AS REAL)                  AS dep_lat,
            CAST(substr(arr_coord,1,instr(arr_coord,',')-1) AS REAL)                  AS arr_lon,
            CAST(substr(arr_coord,instr(arr_coord,',')+1)  AS REAL)                  AS arr_lat
    FROM    flts
),
distances AS (
    /* 4.  Great-circle distance (Haversine formula, Earth radius ≈ 6371 km)        */
    SELECT  flight_id,
            6371 *
            acos(
                  sin(dep_lat * 3.141592653589793/180.0) *
                  sin(arr_lat * 3.141592653589793/180.0) +
                  cos(dep_lat * 3.141592653589793/180.0) *
                  cos(arr_lat * 3.141592653589793/180.0) *
                  cos((arr_lon - dep_lon) * 3.141592653589793/180.0)
            ) AS distance_km
    FROM    coords
)
SELECT printf('%.4f', MAX(distance_km)) AS longest_route_km
FROM   distances;