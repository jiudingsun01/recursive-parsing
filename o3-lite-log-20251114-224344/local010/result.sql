WITH
-- 1.  Parse airport data: get city (English), longitude and latitude
airports AS (
    SELECT
        airport_code,
        json_extract(city,'$.en')            AS city,
        CAST(substr(coordinates, 2, instr(coordinates, ',')-2) AS REAL)                                       AS lon,
        CAST(substr(coordinates, instr(coordinates, ',')+1,
                    length(coordinates) - instr(coordinates, ',') - 2) AS REAL)                               AS lat
    FROM airports_data
),

-- 2.  Compute distance (in km) for every scheduled flight
routes AS (
    SELECT
        f.flight_id,
        ad.city  AS dep_city,
        aa.city  AS arr_city,
        6371 * acos(
              cos(ad.lat * 3.141592653589793 / 180.0)
            * cos(aa.lat * 3.141592653589793 / 180.0)
            * cos((aa.lon - ad.lon) * 3.141592653589793 / 180.0)
            + sin(ad.lat * 3.141592653589793 / 180.0)
            * sin(aa.lat * 3.141592653589793 / 180.0)
        )        AS distance_km
    FROM flights        AS f
    JOIN airports       AS ad ON ad.airport_code = f.departure_airport
    JOIN airports       AS aa ON aa.airport_code = f.arrival_airport
    WHERE ad.city <> aa.city        -- ignore flights within the same city
),

-- 3.  Convert every flight to an unordered city-pair
city_pairs AS (
    SELECT
        CASE WHEN dep_city < arr_city THEN dep_city ELSE arr_city END AS city1,
        CASE WHEN dep_city < arr_city THEN arr_city ELSE dep_city END AS city2,
        distance_km
    FROM routes
),

-- 4.  Average distance for each unique city-pair
avg_pair_distance AS (
    SELECT
        city1,
        city2,
        AVG(distance_km) AS avg_distance
    FROM city_pairs
    GROUP BY city1, city2
),

-- 5.  Put every pair into one of the required distance buckets
bucketed AS (
    SELECT
        city1,
        city2,
        CASE
            WHEN avg_distance < 1000 THEN '0'
            WHEN avg_distance < 2000 THEN '1000'
            WHEN avg_distance < 3000 THEN '2000'
            WHEN avg_distance < 4000 THEN '3000'
            WHEN avg_distance < 5000 THEN '4000'
            WHEN avg_distance < 6000 THEN '5000'
            ELSE '6000+'
        END AS bucket
    FROM avg_pair_distance
),

-- 6.  Count pairs per bucket
counts AS (
    SELECT bucket, COUNT(*) AS cnt
    FROM bucketed
    GROUP BY bucket
),

-- 7.  Ensure every bucket is present (missing ones treated as zero)
all_buckets AS (
    SELECT '0'    AS bucket UNION ALL
    SELECT '1000' UNION ALL
    SELECT '2000' UNION ALL
    SELECT '3000' UNION ALL
    SELECT '4000' UNION ALL
    SELECT '5000' UNION ALL
    SELECT '6000+'
),

bucket_counts AS (
    SELECT
        b.bucket,
        COALESCE(c.cnt, 0) AS cnt
    FROM all_buckets AS b
    LEFT JOIN counts  AS c USING (bucket)
)

-- 8.  Answer: the smallest number of pairs among all buckets
SELECT MIN(cnt) AS min_unique_city_pairs_in_rarest_distance_range
FROM bucket_counts;