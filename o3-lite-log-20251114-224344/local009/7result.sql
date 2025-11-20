WITH airport_coords AS (
    SELECT
        airport_code,
        /* longitude  */
        CAST(
            SUBSTR(coordinates, 2, INSTR(coordinates, ',') - 2) AS REAL
        ) AS lon,
        /* latitude */
        CAST(
            SUBSTR(
                coordinates,
                INSTR(coordinates, ',') + 1,
                INSTR(coordinates, ')') - INSTR(coordinates, ',') - 1
            ) AS REAL
        ) AS lat,
        city
    FROM airports_data
),
abakan_flights AS (
    SELECT  f.flight_id,
            dep.airport_code  AS dep_code,
            arr.airport_code  AS arr_code,
            dep.lat  AS dep_lat,
            dep.lon  AS dep_lon,
            arr.lat  AS arr_lat,
            arr.lon  AS arr_lon
    FROM flights               AS f
    JOIN airport_coords AS dep ON dep.airport_code = f.departure_airport
    JOIN airport_coords AS arr ON arr.airport_code = f.arrival_airport
    /* keep only flights where Abakan is either the origin or destination */
    WHERE dep.city LIKE '%"en": "Abakan"%' 
       OR arr.city LIKE '%"en": "Abakan"%'
),
distances AS (
    SELECT
        2 * 6371 *
        ASIN(
            SQRT(
                POWER(
                    SIN( ((arr_lat - dep_lat) * 3.141592653589793 / 180) / 2 ), 2
                ) +
                COS(dep_lat * 3.141592653589793 / 180) *
                COS(arr_lat * 3.141592653589793 / 180) *
                POWER(
                    SIN( ((arr_lon - dep_lon) * 3.141592653589793 / 180) / 2 ), 2
                )
            )
        ) AS distance_km
    FROM abakan_flights
)
SELECT MAX(distance_km) AS longest_route_distance_km
FROM distances;