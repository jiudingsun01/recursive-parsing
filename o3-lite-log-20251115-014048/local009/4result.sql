WITH
-- 1. find Abakan airport code(s)
abakan_airports AS (
    SELECT airport_code
    FROM airports_data
    WHERE json_extract(city,'$.en') = 'Abakan'
),
-- 2. all flights that start or end in Abakan
aba_flights AS (
    SELECT flight_id,
           departure_airport,
           arrival_airport
    FROM flights
    WHERE departure_airport IN (SELECT airport_code FROM abakan_airports)
       OR arrival_airport   IN (SELECT airport_code FROM abakan_airports)
),
-- 3. join the two airports of every selected flight and keep their coordinates
route_coords AS (
    SELECT f.flight_id,
           dep.coordinates AS dep_coord,
           arr.coordinates AS arr_coord
    FROM aba_flights AS f
    JOIN airports_data AS dep ON dep.airport_code = f.departure_airport
    JOIN airports_data AS arr ON arr.airport_code = f.arrival_airport
),
-- 4. split the point text '(lon,lat)' into numeric longitude / latitude values
parsed AS (
    SELECT
        flight_id,
        CAST(SUBSTR(dep_coord, 2, INSTR(dep_coord, ',') - 2) AS REAL)               AS dep_lon,
        CAST(REPLACE(SUBSTR(dep_coord, INSTR(dep_coord, ',') + 1), ')', '') AS REAL) AS dep_lat,
        CAST(SUBSTR(arr_coord, 2, INSTR(arr_coord, ',') - 2) AS REAL)               AS arr_lon,
        CAST(REPLACE(SUBSTR(arr_coord, INSTR(arr_coord, ',') + 1), ')', '') AS REAL) AS arr_lat
    FROM route_coords
),
-- 5. haversine formula to compute distance (in km) for every route
distances AS (
    SELECT
        flight_id,
        2 * 6371 * 
        asin(
            sqrt(
                pow(sin(((arr_lat - dep_lat) * 0.017453292519943) / 2), 2) +
                cos(dep_lat * 0.017453292519943) *
                cos(arr_lat * 0.017453292519943) *
                pow(sin(((arr_lon - dep_lon) * 0.017453292519943) / 2), 2)
            )
        ) AS distance_km
    FROM parsed
)
-- 6. the maximum (longest) distance
SELECT ROUND(MAX(distance_km), 4) AS longest_distance_km
FROM distances;