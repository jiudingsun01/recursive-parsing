WITH abakan_airports AS (          -- Abakan airport code(s)
    SELECT airport_code
    FROM airports_data
    WHERE json_extract(city,'$.en') = 'Abakan'
),
coords AS (                        -- longitude / latitude in separate columns
    SELECT
        airport_code,
        CAST(substr(coordinates, 2, instr(coordinates, ',')-2) AS REAL)  AS lon,
        CAST(substr(coordinates, instr(coordinates, ',')+1,
                    instr(coordinates, ')')-instr(coordinates, ',')-1) AS REAL) AS lat
    FROM airports_data
),
aba_flights AS (                   -- flights that start or end in Abakan
    SELECT flight_id, departure_airport, arrival_airport
    FROM flights
    WHERE departure_airport IN (SELECT airport_code FROM abakan_airports)
       OR arrival_airport   IN (SELECT airport_code FROM abakan_airports)
),
paired AS (                        -- add coordinates for both ends
    SELECT
        f.flight_id,
        d.lon AS dep_lon, d.lat AS dep_lat,
        a.lon AS arr_lon, a.lat AS arr_lat
    FROM aba_flights f
    JOIN coords d ON d.airport_code = f.departure_airport
    JOIN coords a ON a.airport_code = f.arrival_airport
),
distances AS (                     -- great-circle distance (km) for every flight
    SELECT
        flight_id,
        6371.0 * acos( 
            cos(dep_lat * 3.141592653589793 / 180) *
            cos(arr_lat * 3.141592653589793 / 180) *
            cos((arr_lon - dep_lon) * 3.141592653589793 / 180) +
            sin(dep_lat * 3.141592653589793 / 180) *
            sin(arr_lat * 3.141592653589793 / 180)
        ) AS km
    FROM paired
)
SELECT ROUND(MAX(km), 4) AS longest_route_km
FROM distances;