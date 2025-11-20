WITH airports AS (
    SELECT
        airport_code,
        json_extract(city,'$.en')              AS city,
        CAST(SUBSTR(coordinates, 2,
                    INSTR(coordinates, ',') - 2)          AS REAL) AS lon,
        CAST(SUBSTR(coordinates,
                    INSTR(coordinates, ',') + 1,
                    INSTR(coordinates, ')') - INSTR(coordinates, ',') - 1) AS REAL) AS lat
    FROM airports_data
),
flights_cte AS (
    SELECT
        f.flight_id,
        dep.city  AS city1,
        arr.city  AS city2,
        dep.lat   AS lat1,
        dep.lon   AS lon1,
        arr.lat   AS lat2,
        arr.lon   AS lon2
    FROM flights f
    JOIN airports dep ON dep.airport_code = f.departure_airport
    JOIN airports arr ON arr.airport_code = f.arrival_airport
),
unordered_pairs AS (
    SELECT
        CASE WHEN city1 < city2 THEN city1 ELSE city2 END AS city_a,
        CASE WHEN city1 < city2 THEN city2 ELSE city1 END AS city_b,
        lat1, lon1, lat2, lon2
    FROM flights_cte
    WHERE city1 <> city2      -- ignore flights within the same city
),
distances AS (
    SELECT
        city_a,
        city_b,
        /* Haversine formula, Earth radius ≈ 6371 km */
        6371 * 2 * ASIN(
            SQRT(
                POW(SIN(( (lat2 - lat1) * (3.141592653589793/180) )/2),2) +
                COS(lat1 * (3.141592653589793/180)) *
                COS(lat2 * (3.141592653589793/180)) *
                POW(SIN(( (lon2 - lon1) * (3.141592653589793/180) )/2),2)
            )
        ) AS distance_km
    FROM unordered_pairs
),
avg_distances AS (
    SELECT
        city_a,
        city_b,
        AVG(distance_km) AS avg_distance
    FROM distances
    GROUP BY city_a, city_b
),
bucketed AS (
    SELECT
        CASE
            WHEN avg_distance < 1000 THEN '0'
            WHEN avg_distance < 2000 THEN '1000'
            WHEN avg_distance < 3000 THEN '2000'
            WHEN avg_distance < 4000 THEN '3000'
            WHEN avg_distance < 5000 THEN '4000'
            WHEN avg_distance < 6000 THEN '5000'
            ELSE '6000+'
        END AS distance_range,
        city_a,
        city_b
    FROM avg_distances
),
range_counts AS (
    SELECT
        distance_range,
        COUNT(*) AS pair_cnt
    FROM bucketed
    GROUP BY distance_range
)
SELECT MIN(pair_cnt) AS fewest_pairs
FROM range_counts;