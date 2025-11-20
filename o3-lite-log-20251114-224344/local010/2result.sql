WITH airport_coords AS (
    /* longitude & latitude in degrees + city name for every airport */
    SELECT
        airport_code,
        json_extract(city,'$.en')                               AS city_name,
        CAST(substr(coordinates, 2, instr(coordinates, ',')-2)  AS REAL) AS lon_deg,
        CAST(substr(coordinates,
                    instr(coordinates, ',') + 1,
                    length(coordinates) - instr(coordinates, ',') - 1)    AS REAL) AS lat_deg
    FROM airports_data
),
routes AS (
    /* every flight leg with great-circle distance in kilometres              */
    SELECT
        d.city_name AS dep_city,
        a.city_name AS arr_city,
        6371.0 * acos(
            /* clamp due to possible rounding overflow                        */
            min(1.0,
                max(-1.0,
                    sin(d.lat_deg*0.0174532925199433) * sin(a.lat_deg*0.0174532925199433) +
                    cos(d.lat_deg*0.0174532925199433) * cos(a.lat_deg*0.0174532925199433) *
                    cos((a.lon_deg-d.lon_deg)*0.0174532925199433)
                )
            )
        ) AS distance
    FROM flights f
    JOIN airport_coords d ON d.airport_code = f.departure_airport
    JOIN airport_coords a ON a.airport_code = f.arrival_airport
    WHERE f.departure_airport <> f.arrival_airport
),
city_pairs AS (
    /* make the pair order-independent                                        */
    SELECT
        CASE WHEN dep_city < arr_city THEN dep_city ELSE arr_city END AS city1,
        CASE WHEN dep_city < arr_city THEN arr_city ELSE dep_city END AS city2,
        distance
    FROM routes
),
pair_avg AS (
    /* average distance per unique city-pair                                  */
    SELECT
        city1,
        city2,
        AVG(distance) AS avg_dist
    FROM city_pairs
    GROUP BY city1, city2
),
bucketed AS (
    /* assign each pair to a distance bucket                                  */
    SELECT
        CASE
            WHEN avg_dist < 1000  THEN '0-1000'
            WHEN avg_dist < 2000  THEN '1000-2000'
            WHEN avg_dist < 3000  THEN '2000-3000'
            WHEN avg_dist < 4000  THEN '3000-4000'
            WHEN avg_dist < 5000  THEN '4000-5000'
            WHEN avg_dist < 6000  THEN '5000-6000'
            ELSE '6000+'
        END AS range_bucket
    FROM pair_avg
),
bucket_counts AS (
    /* count pairs per bucket                                                 */
    SELECT
        range_bucket,
        COUNT(*) AS pair_cnt
    FROM bucketed
    GROUP BY range_bucket
),
all_buckets AS (
    /* ensure buckets with zero pairs are present                             */
    SELECT '0-1000'   AS range_bucket UNION ALL
    SELECT '1000-2000' UNION ALL
    SELECT '2000-3000' UNION ALL
    SELECT '3000-4000' UNION ALL
    SELECT '4000-5000' UNION ALL
    SELECT '5000-6000' UNION ALL
    SELECT '6000+' 
)
SELECT MIN(COALESCE(bc.pair_cnt,0)) AS fewest_unique_city_pairs
FROM all_buckets ab
LEFT JOIN bucket_counts bc USING(range_bucket);