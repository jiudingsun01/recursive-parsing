WITH airport_coords AS (
    SELECT
        airport_code,
        json_extract(city,'$.en')           AS city_name,
        CAST(substr(coordinates,2,instr(coordinates,',')-2) AS REAL)                     AS lon,
        CAST(substr(coordinates,
                    instr(coordinates,',')+1,
                    instr(coordinates,')')-instr(coordinates,',')-1) AS REAL)            AS lat
    FROM airports_data
),
flight_distances AS (
    /* distance of every scheduled flight (great-circle, km) */
    SELECT
        CASE WHEN ac1.city_name < ac2.city_name THEN ac1.city_name ELSE ac2.city_name END AS city1,
        CASE WHEN ac1.city_name < ac2.city_name THEN ac2.city_name ELSE ac1.city_name END AS city2,
        6371 * acos(
              cos(ac1.lat*0.017453292519943295)
            * cos(ac2.lat*0.017453292519943295)
            * cos(ac2.lon*0.017453292519943295 - ac1.lon*0.017453292519943295)
            + sin(ac1.lat*0.017453292519943295)
            * sin(ac2.lat*0.017453292519943295)
        )                                                                                 AS distance_km
    FROM flights f
    JOIN airport_coords ac1 ON ac1.airport_code = f.departure_airport
    JOIN airport_coords ac2 ON ac2.airport_code = f.arrival_airport
),
city_pair_avg AS (
    /* average distance for every unordered city pair */
    SELECT
        city1,
        city2,
        AVG(distance_km) AS avg_dist
    FROM flight_distances
    GROUP BY city1, city2
),
range_list AS (
    /* predefined distance buckets */
    SELECT '0'     AS range_lbl, 0     AS min_d, 1000     AS max_d UNION ALL
    SELECT '1000'  , 1000 , 2000 UNION ALL
    SELECT '2000'  , 2000 , 3000 UNION ALL
    SELECT '3000'  , 3000 , 4000 UNION ALL
    SELECT '4000'  , 4000 , 5000 UNION ALL
    SELECT '5000'  , 5000 , 6000 UNION ALL
    SELECT '6000+' , 6000 , 1000000
),
pairs_per_range AS (
    /* how many unique city pairs fall into every bucket */
    SELECT
        rl.range_lbl,
        COUNT(cpa.avg_dist) AS pair_cnt
    FROM range_list rl
    LEFT JOIN city_pair_avg cpa
           ON cpa.avg_dist >= rl.min_d
          AND cpa.avg_dist <  rl.max_d
    GROUP BY rl.range_lbl
)
SELECT MIN(pair_cnt) AS min_pairs
FROM   pairs_per_range;