WITH abakan_airports AS (
    /* Airports that belong to the city Abakan */
    SELECT airport_code
    FROM airports_data
    WHERE json_extract(city, '$.en') = 'Abakan'
       OR json_extract(airport_name, '$.en') LIKE '%Abakan%'
),
coords AS (
    /* Separate longitude and latitude from the “point” string */
    SELECT 
        airport_code,
        CAST(
            TRIM(
                SUBSTR(coordinates, 2, INSTR(coordinates, ',') - 2)
            ) 
        AS REAL)                       AS lon,
        CAST(
            TRIM(
                REPLACE(
                    SUBSTR(coordinates, INSTR(coordinates, ',') + 1),
                ')','')
            )
        AS REAL)                       AS lat
    FROM airports_data
),
abakan_flights AS (
    /* Every route where Abakan is either departure or arrival */
    SELECT DISTINCT
           departure_airport,
           arrival_airport
    FROM flights
    WHERE departure_airport IN (SELECT airport_code FROM abakan_airports)
       OR arrival_airport   IN (SELECT airport_code FROM abakan_airports)
),
distances AS (
    /* Great-circle distance (Haversine / law of cosines) in kilometres */
    SELECT
        6371 * ACOS(
              COS(c1.lat * 0.017453292519943295)
            * COS(c2.lat * 0.017453292519943295)
            * COS((c2.lon - c1.lon) * 0.017453292519943295)
            + SIN(c1.lat * 0.017453292519943295)
            * SIN(c2.lat * 0.017453292519943295)
        ) AS distance_km
    FROM abakan_flights f
    JOIN coords c1 ON c1.airport_code = f.departure_airport
    JOIN coords c2 ON c2.airport_code = f.arrival_airport
)
SELECT MAX(distance_km) AS longest_distance_km
FROM distances;