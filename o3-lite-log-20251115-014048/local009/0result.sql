WITH abakan_airport AS (       -- 1. find airport code(s) of Abakan
    SELECT airport_code
    FROM airports_data
    WHERE LOWER(city ->> 'en') = 'abakan'
),
flights_abakan AS (            -- 2. pick every flight that departs from or arrives to Abakan
    SELECT flight_id,
           departure_airport,
           arrival_airport
    FROM flights
    WHERE departure_airport IN (SELECT airport_code FROM abakan_airport)
       OR arrival_airport   IN (SELECT airport_code FROM abakan_airport)
),
coords AS (                    -- 3. turn the “(lon,lat)” text into separate numeric columns
    SELECT airport_code,
           CAST(SUBSTR(coordinates, 2, INSTR(coordinates, ',') - 2) AS REAL)   AS lon,
           CAST(SUBSTR(coordinates,
                        INSTR(coordinates, ',') + 1,
                        LENGTH(coordinates) - INSTR(coordinates, ',') - 1) AS REAL) AS lat
    FROM airports_data
),
distances AS (                 -- 4. Haversine formula (Earth radius ≈ 6 371 km)
    SELECT
        2 * 6371 *
        ASIN(
            SQRT(
                  SIN(((a.lat - d.lat) * 3.141592653589793 / 180.0) / 2.0)
                * SIN(((a.lat - d.lat) * 3.141592653589793 / 180.0) / 2.0)
              + COS(d.lat * 3.141592653589793 / 180.0)
                * COS(a.lat * 3.141592653589793 / 180.0)
                * SIN(((a.lon - d.lon) * 3.141592653589793 / 180.0) / 2.0)
                * SIN(((a.lon - d.lon) * 3.141592653589793 / 180.0) / 2.0)
            )
        ) AS distance_km
    FROM flights_abakan  f
    JOIN coords          d ON d.airport_code = f.departure_airport
    JOIN coords          a ON a.airport_code = f.arrival_airport
)
SELECT MAX(distance_km) AS longest_route_distance_km   -- 5. result
FROM distances;