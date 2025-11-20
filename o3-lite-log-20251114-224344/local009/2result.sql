WITH abakan_airports AS (
    /* Airport(s) that serve the city of Abakan */
    SELECT airport_code
    FROM airports_data
    WHERE airport_name LIKE '%Abakan%'
       OR city         LIKE '%Abakan%'
),
abakan_flights AS (
    /* Flights that depart from, or arrive to, Abakan */
    SELECT flight_id,
           departure_airport,
           arrival_airport
    FROM   flights
    WHERE  departure_airport IN (SELECT airport_code FROM abakan_airports)
       OR  arrival_airport   IN (SELECT airport_code FROM abakan_airports)
),
coords AS (
    /* Coordinates of both ends of every Abakan-related flight */
    SELECT  f.flight_id,
            dep.coordinates AS dep_coord,
            arr.coordinates AS arr_coord
    FROM    abakan_flights f
    JOIN    airports_data dep ON dep.airport_code = f.departure_airport
    JOIN    airports_data arr ON arr.airport_code = f.arrival_airport
),
parsed AS (
    /* Split the (lon,lat) point literal into numeric longitude/latitude */
    SELECT  flight_id,
            CAST(SUBSTR(dep_coord, 2,
                        INSTR(dep_coord, ',') - 2)                         AS REAL) AS dep_lon,
            CAST(SUBSTR(dep_coord,
                        INSTR(dep_coord, ',') + 1,
                        INSTR(dep_coord, ')') - INSTR(dep_coord, ',') - 1) AS REAL) AS dep_lat,
            CAST(SUBSTR(arr_coord, 2,
                        INSTR(arr_coord, ',') - 2)                         AS REAL) AS arr_lon,
            CAST(SUBSTR(arr_coord,
                        INSTR(arr_coord, ',') + 1,
                        INSTR(arr_coord, ')') - INSTR(arr_coord, ',') - 1) AS REAL) AS arr_lat
    FROM    coords
),
distances AS (
    /* Haversine distance in kilometres for each Abakan-related flight */
    SELECT  flight_id,
            6371.0 * 2 *
            ASIN(
                 SQRT(
                     POW(SIN(RADIANS(arr_lat - dep_lat) / 2), 2) +
                     COS(RADIANS(dep_lat)) * COS(RADIANS(arr_lat)) *
                     POW(SIN(RADIANS(arr_lon - dep_lon) / 2), 2)
                 )
            ) AS distance_km
    FROM    parsed
)
SELECT MAX(distance_km) AS longest_route_km
FROM   distances;