WITH
-- 1. take airport code, city (English), longitude and latitude in degrees
airport_coords AS (
    SELECT
        airport_code,
        json_extract(city,'$.en')            AS city,
        CAST(substr(coordinates, 2, instr(coordinates, ',')-2)                AS REAL) AS lon_deg,
        CAST(substr(coordinates, instr(coordinates, ',')+1,
                    length(coordinates)-instr(coordinates, ',')-1)            AS REAL) AS lat_deg
    FROM airports_data
),

-- 2. join flights with the two airports that form every route
routes AS (
    SELECT
        f.flight_id,
        d.city  AS city_from,
        a.city  AS city_to,
        d.lat_deg AS lat1,
        d.lon_deg AS lon1,
        a.lat_deg AS lat2,
        a.lon_deg AS lon2
    FROM flights            AS f
    JOIN airport_coords AS d ON d.airport_code = f.departure_airport
    JOIN airport_coords AS a ON a.airport_code = f.arrival_airport
),

-- 3. distance for every flight (Haversine formula, earth-radius ≈ 6371 km)
distances AS (
    SELECT
        flight_id,
        city_from,
        city_to,
        2*6371*asin(
            sqrt(
                  pow( sin( (radians(lat2-lat1))/2 ), 2 )
                + cos( radians(lat1) ) * cos( radians(lat2) )
                  * pow( sin( (radians(lon2-lon1))/2 ), 2 )
            )
        ) AS dist_km
    FROM routes
),

-- 4. make city pairs direction-independent and take average distance
city_pair_avg AS (
    SELECT
        CASE WHEN city_from < city_to THEN city_from ELSE city_to END AS city_a,
        CASE WHEN city_from < city_to THEN city_to ELSE city_from END AS city_b,
        AVG(dist_km) AS avg_dist
    FROM distances
    GROUP BY city_a, city_b
),

-- 5. preset the required distance bins
bins AS (
    SELECT 0    AS lo, 1000 AS hi, '0-1000'      AS bin UNION ALL
    SELECT 1000, 2000, '1000-2000'               UNION ALL
    SELECT 2000, 3000, '2000-3000'               UNION ALL
    SELECT 3000, 4000, '3000-4000'               UNION ALL
    SELECT 4000, 5000, '4000-5000'               UNION ALL
    SELECT 5000, 6000, '5000-6000'               UNION ALL
    SELECT 6000, 99999,'6000+'
),

-- 6. assign every city pair to its bin and count pairs per bin
pairs_per_bin AS (
    SELECT
        b.bin,
        COUNT(c.city_a) AS pair_cnt
    FROM bins b
    LEFT JOIN city_pair_avg c
           ON c.avg_dist >= b.lo
          AND c.avg_dist <  b.hi
    GROUP BY b.bin
)

-- 7. pick the smallest (fewest) number of pairs among all bins
SELECT MIN(pair_cnt) AS min_pairs_in_sparsest_range
FROM   pairs_per_bin;