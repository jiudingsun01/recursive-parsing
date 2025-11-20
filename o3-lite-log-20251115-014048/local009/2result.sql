WITH airports AS (
    -- take every airport and split its "(lon,lat)" string into numeric columns,
    -- keep the city names for further filtering
    SELECT
        airport_code,
        CAST(substr(coordinates, 2, instr(coordinates, ',') - 2) AS REAL)  AS lon_deg,
        CAST(substr(coordinates, instr(coordinates, ',') + 1,
                    length(coordinates) - instr(coordinates, ',') - 1) AS REAL) AS lat_deg,
        json_extract(city,'$.en') AS city_en,
        json_extract(city,'$.ru') AS city_ru
    FROM airports_data
),
abakan_airports AS (
    -- airport codes that belong to Abakan
    SELECT airport_code
    FROM airports
    WHERE city_en = 'Abakan'
       OR city_ru = 'Абакан'
),
abakan_flights AS (
    -- every flight where Abakan is either the departure or the destination
    SELECT flight_id, departure_airport, arrival_airport
    FROM flights
    WHERE departure_airport IN (SELECT airport_code FROM abakan_airports)
       OR arrival_airport   IN (SELECT airport_code FROM abakan_airports)
),
coords AS (
    -- add numeric coordinates of both ends of every selected flight
    SELECT
        f.flight_id,
        d.lat_deg AS dep_lat,
        d.lon_deg AS dep_lon,
        a.lat_deg AS arr_lat,
        a.lon_deg AS arr_lon
    FROM abakan_flights f
    JOIN airports d ON d.airport_code = f.departure_airport
    JOIN airports a ON a.airport_code = f.arrival_airport
),
distances AS (
    -- great-circle distance (Haversine formula) in kilometres
    SELECT
        flight_id,
        2 * 6371 * 
        asin(
            sqrt(
                pow( sin( ( (arr_lat - dep_lat) * 0.017453292519943295 ) / 2 ), 2 ) +
                cos( dep_lat * 0.017453292519943295 ) *
                cos( arr_lat * 0.017453292519943295 ) *
                pow( sin( ( (arr_lon - dep_lon) * 0.017453292519943295 ) / 2 ), 2 )
            )
        ) AS km_distance
    FROM coords
)
SELECT 
    MAX(km_distance) AS longest_distance_km
FROM distances;