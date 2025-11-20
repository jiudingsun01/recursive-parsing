WITH
abakan AS (
    -- 1. find Abakan airport code
    SELECT airport_code
    FROM airports_data
    WHERE json_extract(city,'$.en') = 'Abakan'
),
routes AS (
    -- 2. all distinct routes that start or end in Abakan
    SELECT DISTINCT departure_airport AS dep,
           arrival_airport   AS arr
    FROM flights
    WHERE departure_airport IN (SELECT airport_code FROM abakan)
       OR arrival_airport   IN (SELECT airport_code FROM abakan)
),
coords AS (
    -- 3. attach coordinates of both airports
    SELECT r.*,
           d.coordinates AS dep_coord,
           a.coordinates AS arr_coord
    FROM routes r
    JOIN airports_data d ON d.airport_code = r.dep
    JOIN airports_data a ON a.airport_code = r.arr
),
parsed AS (
    -- 4. split coordinates into numeric longitude / latitude
    SELECT
        dep,
        arr,
        CAST(substr(dep_coord,2, instr(dep_coord,',')-2) AS REAL)  AS lon1,
        CAST(substr(dep_coord, instr(dep_coord,',')+1,
             length(dep_coord)-instr(dep_coord,',')-1) AS REAL)    AS lat1,
        CAST(substr(arr_coord,2, instr(arr_coord,',')-2) AS REAL)  AS lon2,
        CAST(substr(arr_coord, instr(arr_coord,',')+1,
             length(arr_coord)-instr(arr_coord,',')-1) AS REAL)    AS lat2
    FROM coords
),
distances AS (
    -- 5. haversine distance in km (R = 6371 km)
    SELECT
        dep,
        arr,
        6371.0 * 2 *
        ASIN(
            SQRT(
                (SIN((lat2-lat1)*0.017453292519943295/2) *
                 SIN((lat2-lat1)*0.017453292519943295/2)) +
                COS(lat1*0.017453292519943295) *
                COS(lat2*0.017453292519943295) *
                (SIN((lon2-lon1)*0.017453292519943295/2) *
                 SIN((lon2-lon1)*0.017453292519943295/2))
            )
        ) AS distance_km
    FROM parsed
)
SELECT MAX(distance_km) AS longest_distance_km
FROM distances;