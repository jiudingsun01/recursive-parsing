WITH
-- 1.  Abakan airport code(s)
abakan_airports AS (
    SELECT airport_code
    FROM airports_data
    WHERE json_extract(city,'$.en') = 'Abakan'
),

-- 2.  Flights that start from or arrive to Abakan
aba_flights AS (
    SELECT flight_id,
           departure_airport,
           arrival_airport
    FROM flights
    WHERE departure_airport IN (SELECT airport_code FROM abakan_airports)
       OR arrival_airport   IN (SELECT airport_code FROM abakan_airports)
),

-- 3.  Airport coordinates split into longitude / latitude (as REAL)
airport_coords AS (
    SELECT
        airport_code,
        CAST( substr(coord, 1, instr(coord, ',')-1) AS REAL) AS lon,
        CAST( substr(coord, instr(coord, ',')+1)      AS REAL) AS lat
    FROM (
        SELECT
            airport_code,
            REPLACE(REPLACE(coordinates,'(',''),')','') AS coord
        FROM airports_data
    )
),

-- 4.  Attach coordinates to every relevant flight
routes AS (
    SELECT
        f.flight_id,
        d.lon AS dep_lon, d.lat AS dep_lat,
        a.lon AS arr_lon, a.lat AS arr_lat
    FROM aba_flights            f
    JOIN airport_coords AS d ON d.airport_code = f.departure_airport
    JOIN airport_coords AS a ON a.airport_code = f.arrival_airport
),

-- 5.  Haversine distance (in kilometers) for each route
distances AS (
    SELECT
        flight_id,
        12742 * asin(                               -- 2 * 6371
            sqrt(
                  sin( ((arr_lat - dep_lat) * 0.0174532925199433) / 2 )
                * sin( ((arr_lat - dep_lat) * 0.0174532925199433) / 2 )
              + cos( dep_lat * 0.0174532925199433 )
                * cos( arr_lat * 0.0174532925199433 )
                * sin( ((arr_lon - dep_lon) * 0.0174532925199433) / 2 )
                * sin( ((arr_lon - dep_lon) * 0.0174532925199433) / 2 )
            )
        ) AS distance_km
    FROM routes
)

-- 6.  Longest distance where Abakan participates
SELECT
    MAX(distance_km) AS longest_distance_km
FROM distances;