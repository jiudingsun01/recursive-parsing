WITH flight_coords AS (
    SELECT
        f.flight_id,
        json_extract(dep.city, '$.en')  AS dep_city,
        json_extract(arr.city, '$.en')  AS arr_city,

        /* Departure longitude & latitude */
        CAST(substr(dep.coordinates, 2,
                    instr(dep.coordinates, ',') - 2)                    AS REAL) AS dep_lon,
        CAST(substr(dep.coordinates,
                    instr(dep.coordinates, ',') + 1,
                    length(dep.coordinates) - instr(dep.coordinates, ',') - 1) AS REAL) AS dep_lat,

        /* Arrival longitude & latitude */
        CAST(substr(arr.coordinates, 2,
                    instr(arr.coordinates, ',') - 2)                    AS REAL) AS arr_lon,
        CAST(substr(arr.coordinates,
                    instr(arr.coordinates, ',') + 1,
                    length(arr.coordinates) - instr(arr.coordinates, ',') - 1) AS REAL) AS arr_lat
    FROM flights            AS f
    JOIN airports_data dep  ON dep.airport_code = f.departure_airport
    JOIN airports_data arr  ON arr.airport_code = f.arrival_airport
),
flight_dist AS (
    /* distance between any two airports that have flights */
    SELECT
        CASE WHEN dep_city < arr_city THEN dep_city ELSE arr_city END AS city1,
        CASE WHEN dep_city < arr_city THEN arr_city ELSE dep_city END AS city2,

        /* Haversine formula (Earth radius ≈ 6 371 km) */
        2 * 6371 *
        ASIN(
            SQRT(
                POWER(SIN(((arr_lat - dep_lat) * 3.141592653589793 / 180) / 2), 2) +
                COS(dep_lat * 3.141592653589793 / 180) *
                COS(arr_lat * 3.141592653589793 / 180) *
                POWER(SIN(((arr_lon - dep_lon) * 3.141592653589793 / 180) / 2), 2)
            )
        ) AS dist_km
    FROM flight_coords
),
pair_avg AS (
    /* average distance for every unordered city pair */
    SELECT
        city1,
        city2,
        AVG(dist_km) AS avg_dist
    FROM flight_dist
    GROUP BY city1, city2
),
bucketed AS (
    /* put every pair into a distance range */
    SELECT
        CASE
            WHEN avg_dist < 1000 THEN '0'
            WHEN avg_dist < 2000 THEN '1000'
            WHEN avg_dist < 3000 THEN '2000'
            WHEN avg_dist < 4000 THEN '3000'
            WHEN avg_dist < 5000 THEN '4000'
            WHEN avg_dist < 6000 THEN '5000'
            ELSE '6000+'
        END AS distance_range
    FROM pair_avg
),
range_counts AS (
    SELECT
        distance_range,
        COUNT(*) AS pair_cnt
    FROM bucketed
    GROUP BY distance_range
)
SELECT MIN(pair_cnt) AS fewest_unique_city_pairs
FROM range_counts;