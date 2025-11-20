WITH abakan_airports AS (
    /* Airports that serve the city of Abakan (IATA code ABA) */
    SELECT airport_code
    FROM airports_data
    WHERE airport_code = 'ABA'
       OR city LIKE '%Abakan%'
),
abakan_routes AS (
    /* Distinct airport pairs where Abakan is either origin or destination */
    SELECT DISTINCT departure_airport AS dep,
           arrival_airport   AS arr
    FROM flights
    WHERE departure_airport IN (SELECT airport_code FROM abakan_airports)
       OR arrival_airport   IN (SELECT airport_code FROM abakan_airports)
),
coords AS (
    /* Longitude and latitude (as REAL) parsed from the “point” text */
    SELECT airport_code,
           CAST(SUBSTR(coordinates, 2, INSTR(coordinates, ',') - 2) AS REAL)               AS lon,
           CAST(REPLACE(SUBSTR(coordinates, INSTR(coordinates, ',') + 1), ')', '') AS REAL) AS lat
    FROM airports_data
),
distances AS (
    /* Haversine great-circle distance between the two airports of every route */
    SELECT
        r.dep,
        r.arr,
        2.0 * 6371.0 *                                  -- Earth radius ≈ 6371 km
        ASIN(
            SQRT(
                (SIN( ((c2.lat - c1.lat) * 0.017453292519943295) / 2.0 ) *
                 SIN( ((c2.lat - c1.lat) * 0.017453292519943295) / 2.0 )) +
                COS( c1.lat * 0.017453292519943295 ) *
                COS( c2.lat * 0.017453292519943295 ) *
                (SIN( ((c2.lon - c1.lon) * 0.017453292519943295) / 2.0 ) *
                 SIN( ((c2.lon - c1.lon) * 0.017453292519943295) / 2.0 ))
            )
        ) AS distance_km
    FROM abakan_routes r
    JOIN coords c1 ON c1.airport_code = r.dep
    JOIN coords c2 ON c2.airport_code = r.arr
)
SELECT MAX(distance_km) AS longest_abakan_route_km
FROM distances;