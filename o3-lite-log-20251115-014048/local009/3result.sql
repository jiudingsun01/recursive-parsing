WITH abakan_airports AS (          -- 1. Airport(s) that serve Abakan
    SELECT airport_code
    FROM airports_data
    WHERE json_extract(city,'$.en') = 'Abakan'
),
abakan_routes AS (                 -- 2. Every route where Abakan is either origin or destination
    SELECT DISTINCT departure_airport ,
                    arrival_airport
    FROM flights
    WHERE departure_airport IN (SELECT airport_code FROM abakan_airports)
       OR arrival_airport   IN (SELECT airport_code FROM abakan_airports)
),
coords AS (                        -- 3. Attach coordinates of both airports
    SELECT r.*,
           d.coordinates AS dep_coord ,
           a.coordinates AS arr_coord
    FROM abakan_routes r
    JOIN airports_data d ON d.airport_code = r.departure_airport
    JOIN airports_data a ON a.airport_code = r.arrival_airport
),
parsed AS (                        -- 4. Parse “(lon,lat)” into numeric lon / lat columns
    SELECT *,
           CAST(substr(t1,1,instr(t1,',')-1) AS REAL) AS dep_lon,
           CAST(substr(t1,instr(t1,',')+1)           AS REAL) AS dep_lat,
           CAST(substr(t2,1,instr(t2,',')-1) AS REAL) AS arr_lon,
           CAST(substr(t2,instr(t2,',')+1)           AS REAL) AS arr_lat
    FROM (
        SELECT *,
               trim(dep_coord,'()') AS t1,
               trim(arr_coord,'()') AS t2
        FROM coords
    )
),
distances AS (                     -- 5. Haversine distance in kilometres
    SELECT *,
           2*6371*asin(
               sqrt(
                     (sin(((arr_lat-dep_lat)*0.017453292519943295/2))
                     * sin(((arr_lat-dep_lat)*0.017453292519943295/2)))
                   + cos(dep_lat*0.017453292519943295)
                     * cos(arr_lat*0.017453292519943295)
                     * (sin(((arr_lon-dep_lon)*0.017453292519943295/2))
                     * sin(((arr_lon-dep_lon)*0.017453292519943295/2)))
               )
           ) AS km
    FROM parsed
)
SELECT ROUND( MAX(km), 4) AS longest_distance_km
FROM   distances;