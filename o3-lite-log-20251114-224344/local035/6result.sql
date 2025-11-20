WITH ordered AS (
    SELECT
        geolocation_state,
        geolocation_city,
        geolocation_zip_code_prefix,
        geolocation_lat,
        geolocation_lng,
        ROW_NUMBER() OVER (
            ORDER BY 
                geolocation_state,
                geolocation_city,
                geolocation_zip_code_prefix,
                geolocation_lat,
                geolocation_lng
        ) AS rn
    FROM olist_geolocation
),
lagged AS (
    SELECT
        geolocation_city                 AS city_curr,
        geolocation_state                AS state_curr,
        geolocation_lat                  AS lat_curr,
        geolocation_lng                  AS lng_curr,
        LAG(geolocation_city)  OVER (ORDER BY rn)  AS city_prev,
        LAG(geolocation_state) OVER (ORDER BY rn)  AS state_prev,
        LAG(geolocation_lat)   OVER (ORDER BY rn)  AS lat_prev,
        LAG(geolocation_lng)   OVER (ORDER BY rn)  AS lng_prev
    FROM ordered
),
distances AS (
    SELECT
        city_prev  AS city1,
        state_prev AS state1,
        city_curr  AS city2,
        state_curr AS state2,
        -- simple Euclidean distance (in degrees) between consecutive latitude-longitude points
        SQRT(
            (lat_curr - lat_prev)*(lat_curr - lat_prev) +
            (lng_curr - lng_prev)*(lng_curr - lng_prev)
        ) AS distance_between
    FROM lagged
    WHERE lat_prev IS NOT NULL               -- skip the very first row (no predecessor)
)
SELECT
    city1      AS previous_city,
    state1     AS previous_state,
    city2      AS current_city,
    state2     AS current_state,
    distance_between
FROM distances
ORDER BY distance_between DESC
LIMIT 1;