WITH abakan_airport AS (
    /* 1. Find the airport code(s) that serve the city Abakan */
    SELECT airport_code
    FROM airports_data
    WHERE json_extract(city,'$.en') = 'Abakan'
),
abakan_routes AS (
    /* 2. Keep every unique route that starts or ends in Abakan */
    SELECT DISTINCT departure_airport,
                    arrival_airport
    FROM flights
    WHERE departure_airport IN (SELECT airport_code FROM abakan_airport)
       OR arrival_airport   IN (SELECT airport_code FROM abakan_airport)
),
coords AS (
    /* 3. Attach coordinates (stored as text '(lon,lat)') for both ends of the route */
    SELECT  r.*,
            ad.coordinates     AS dep_coord,
            aa.coordinates     AS arr_coord
    FROM    abakan_routes r
    JOIN    airports_data ad ON ad.airport_code = r.departure_airport
    JOIN    airports_data aa ON aa.airport_code = r.arrival_airport
),
parsed AS (
    /* 4. Parse the coordinate text into numeric longitude / latitude values */
    SELECT  departure_airport,
            arrival_airport,
            CAST(substr(dep_coord, 2, instr(dep_coord, ',')   - 2) AS REAL) AS dep_lon,
            CAST(substr(dep_coord, instr(dep_coord, ',')+1,
                        instr(dep_coord, ')') - instr(dep_coord, ',') - 1) AS REAL) AS dep_lat,
            CAST(substr(arr_coord, 2, instr(arr_coord, ',')   - 2) AS REAL) AS arr_lon,
            CAST(substr(arr_coord, instr(arr_coord, ',')+1,
                        instr(arr_coord, ')') - instr(arr_coord, ',') - 1) AS REAL) AS arr_lat
    FROM    coords
),
distances AS (
    /* 5. Haversine distance in kilometres */
    SELECT  departure_airport,
            arrival_airport,
            6371 * 2 *
            ASIN(
                SQRT(
                      POWER(SIN(RADIANS((arr_lat - dep_lat) / 2.0)), 2)
                    + COS(RADIANS(dep_lat))
                      * COS(RADIANS(arr_lat))
                      * POWER(SIN(RADIANS((arr_lon - dep_lon) / 2.0)), 2)
                )
            ) AS distance_km
    FROM    parsed
)
SELECT printf('%.4f', MAX(distance_km)) AS longest_distance_km
FROM   distances;