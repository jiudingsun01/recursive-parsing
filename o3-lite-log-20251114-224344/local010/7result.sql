WITH airport_coords AS (
    SELECT
        airport_code,
        CAST(substr(coordinates, 2, instr(coordinates, ',') - 2) AS REAL)          AS lon,
        CAST(substr(coordinates,
                    instr(coordinates, ',') + 1,
                    instr(coordinates, ')') - instr(coordinates, ',') - 1) AS REAL) AS lat,
        json_extract(city, '$.en')                                                 AS city
    FROM airports_data
),
-- take every actually existing route (regardless of direction)
routes AS (
    SELECT DISTINCT
        f.departure_airport AS dep_airport,
        f.arrival_airport   AS arr_airport
    FROM flights AS f
    WHERE f.departure_airport <> f.arrival_airport
),
-- compute great-circle distance for every route
route_dist AS (
    SELECT
        a.city  AS dep_city,
        b.city  AS arr_city,
        6371 * 2 * asin(
            sqrt(
                pow(sin(((b.lat - a.lat) * 3.141592653589793 / 180) / 2), 2) +
                cos(a.lat * 3.141592653589793 / 180) *
                cos(b.lat * 3.141592653589793 / 180) *
                pow(sin(((b.lon - a.lon) * 3.141592653589793 / 180) / 2), 2)
            )
        ) AS dist_km
    FROM routes r
    JOIN airport_coords a ON a.airport_code = r.dep_airport
    JOIN airport_coords b ON b.airport_code = r.arr_airport
),
-- make city pairs direction-free and average distance of all routes between them
city_pair_avg AS (
    SELECT
        CASE WHEN dep_city < arr_city THEN dep_city ELSE arr_city END AS city1,
        CASE WHEN dep_city < arr_city THEN arr_city ELSE dep_city END AS city2,
        AVG(dist_km) AS avg_dist
    FROM route_dist
    GROUP BY city1, city2
),
-- assign every pair to a distance bucket
bucketed AS (
    SELECT
        CASE
            WHEN avg_dist < 1000 THEN '0-999'
            WHEN avg_dist < 2000 THEN '1000-1999'
            WHEN avg_dist < 3000 THEN '2000-2999'
            WHEN avg_dist < 4000 THEN '3000-3999'
            WHEN avg_dist < 5000 THEN '4000-4999'
            WHEN avg_dist < 6000 THEN '5000-5999'
            ELSE '6000+'
        END AS range_label
    FROM city_pair_avg
),
-- count pairs per bucket
bucket_counts AS (
    SELECT range_label, COUNT(*) AS pair_cnt
    FROM bucketed
    GROUP BY range_label
)
-- answer: the size of the smallest bucket
SELECT pair_cnt
FROM bucket_counts
ORDER BY pair_cnt
LIMIT 1;