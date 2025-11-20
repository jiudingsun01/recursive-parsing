WITH flights_geo AS (          -- 1.  airports of every scheduled flight
    SELECT  f.flight_id,
            json_extract(d.city,'$.en')  AS city_from,
            json_extract(a.city,'$.en')  AS city_to,
            replace(replace(d.coordinates,'(',''),')','') AS coord_from,   -- "lon,lat"
            replace(replace(a.coordinates,'(',''),')','') AS coord_to
    FROM    flights              AS f
    JOIN    airports_data        AS d ON d.airport_code = f.departure_airport
    JOIN    airports_data        AS a ON a.airport_code = f.arrival_airport
),
coords AS (                     -- 2.  split the coordinates into numbers
    SELECT
        CASE WHEN city_from < city_to THEN city_from ELSE city_to END AS city1,
        CASE WHEN city_from < city_to THEN city_to   ELSE city_from END AS city2,
        CAST(substr(coord_from,1,instr(coord_from,',')-1) AS REAL)                    AS lon1,
        CAST(substr(coord_from,instr(coord_from,',')+1)            AS REAL)           AS lat1,
        CAST(substr(coord_to  ,1,instr(coord_to  ,',')-1) AS REAL)                    AS lon2,
        CAST(substr(coord_to  ,instr(coord_to  ,',')+1)            AS REAL)           AS lat2
    FROM flights_geo
),
distances AS (                  -- 3.  great-circle distance (Haversine, km) for every route
    SELECT
        city1,
        city2,
        2 * 6371.0 * 
        asin(
             sqrt( 
                 (sin(((lat2-lat1)*0.017453292519943295)/2))*(sin(((lat2-lat1)*0.017453292519943295)/2)) +
                 cos(lat1*0.017453292519943295)*cos(lat2*0.017453292519943295)*
                 (sin(((lon2-lon1)*0.017453292519943295)/2))*(sin(((lon2-lon1)*0.017453292519943295)/2))
             )
        ) AS distance_km
    FROM coords
),
avg_pair_dist AS (              -- 4.  average distance per (unordered) city pair
    SELECT  city1,
            city2,
            AVG(distance_km) AS avg_dist
    FROM    distances
    GROUP BY city1, city2
),
buckets AS (                    -- 5.  assign each pair to a distance range
    SELECT
        CASE
            WHEN avg_dist < 1000 THEN '0'
            WHEN avg_dist < 2000 THEN '1000'
            WHEN avg_dist < 3000 THEN '2000'
            WHEN avg_dist < 4000 THEN '3000'
            WHEN avg_dist < 5000 THEN '4000'
            WHEN avg_dist < 6000 THEN '5000'
            ELSE '6000+'
        END AS range_tag
    FROM avg_pair_dist
),
all_ranges AS (                 -- 6.  make sure even empty ranges are present
    SELECT '0'     AS range_tag UNION ALL
    SELECT '1000'  UNION ALL
    SELECT '2000'  UNION ALL
    SELECT '3000'  UNION ALL
    SELECT '4000'  UNION ALL
    SELECT '5000'  UNION ALL
    SELECT '6000+'
),
range_counts AS (               -- 7.  count pairs in every range
    SELECT
        ar.range_tag,
        COUNT(b.range_tag) AS pair_cnt
    FROM all_ranges ar
    LEFT JOIN buckets b ON b.range_tag = ar.range_tag
    GROUP BY ar.range_tag
)
SELECT MIN(pair_cnt) AS fewest_pairs      -- 8.  answer: smallest number of city pairs among ranges
FROM   range_counts;