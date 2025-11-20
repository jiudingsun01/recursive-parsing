WITH abakan_routes AS (
    SELECT
        f.flight_id,
        -- departure airport coordinates
        CAST(SUBSTR(a_dep.coordinates, 2,
             INSTR(a_dep.coordinates, ',') - 2) AS REAL)           AS dep_lon,
        CAST(SUBSTR(a_dep.coordinates,
             INSTR(a_dep.coordinates, ',') + 1,
             INSTR(a_dep.coordinates, ')') - INSTR(a_dep.coordinates, ',') - 1) AS REAL) AS dep_lat,
        -- arrival airport coordinates
        CAST(SUBSTR(a_arr.coordinates, 2,
             INSTR(a_arr.coordinates, ',') - 2) AS REAL)           AS arr_lon,
        CAST(SUBSTR(a_arr.coordinates,
             INSTR(a_arr.coordinates, ',') + 1,
             INSTR(a_arr.coordinates, ')') - INSTR(a_arr.coordinates, ',') - 1) AS REAL) AS arr_lat
    FROM flights            AS f
    JOIN airports_data      AS a_dep ON a_dep.airport_code = f.departure_airport
    JOIN airports_data      AS a_arr ON a_arr.airport_code = f.arrival_airport
    WHERE json_extract(a_dep.city, '$.en') = 'Abakan'
       OR json_extract(a_arr.city, '$.en') = 'Abakan'
),
distances AS (
    SELECT
        flight_id,
        2 * 6371 * asin(
            MIN(
                1,
                sqrt(
                      sin(((arr_lat - dep_lat) * 3.141592653589793 / 180) / 2) * 
                      sin(((arr_lat - dep_lat) * 3.141592653589793 / 180) / 2) +
                      cos( dep_lat * 3.141592653589793 / 180 ) *
                      cos( arr_lat * 3.141592653589793 / 180 ) *
                      sin(((arr_lon - dep_lon) * 3.141592653589793 / 180) / 2) *
                      sin(((arr_lon - dep_lon) * 3.141592653589793 / 180) / 2)
                )
            )
        ) AS distance_km
    FROM abakan_routes
)
SELECT MAX(distance_km) AS longest_distance_km
FROM distances;