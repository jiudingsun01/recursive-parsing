WITH abakan_airports AS (
    -- Abakan city airport(s)
    SELECT airport_code
    FROM airports_data
    WHERE json_extract(city, '$.en') = 'Abakan'
),
airport_coords AS (
    -- Longitude / latitude for every airport
    SELECT
        airport_code,
        CAST(substr(c, 1, instr(c, ',') - 1) AS REAL)                  AS lon,
        CAST(substr(c, instr(c, ',') + 1)        AS REAL)              AS lat
    FROM (
        SELECT
            airport_code,
            REPLACE(REPLACE(coordinates, '(', ''), ')', '') AS c
        FROM airports_data
    )
),
related_flights AS (
    -- All flights where Abakan is either origin or destination
    SELECT flight_id, departure_airport, arrival_airport
    FROM flights
    WHERE   departure_airport IN (SELECT airport_code FROM abakan_airports)
        OR  arrival_airport   IN (SELECT airport_code FROM abakan_airports)
),
distances AS (
    -- Great-circle distance (Haversine) in kilometres
    SELECT
        6371.0 * acos(
            sin(dep.lat * PI() / 180.0) * sin(arr.lat * PI() / 180.0) +
            cos(dep.lat * PI() / 180.0) * cos(arr.lat * PI() / 180.0) *
            cos((arr.lon - dep.lon) * PI() / 180.0)
        ) AS distance_km
    FROM related_flights f
    JOIN airport_coords dep ON dep.airport_code = f.departure_airport
    JOIN airport_coords arr ON arr.airport_code = f.arrival_airport
)
SELECT MAX(distance_km) AS longest_route_km
FROM distances;