WITH ordered AS (
    SELECT
        geolocation_state,
        geolocation_city,
        geolocation_zip_code_prefix,
        geolocation_lat,
        geolocation_lng,
        LAG(geolocation_state) OVER (
            ORDER BY geolocation_state,
                     geolocation_city,
                     geolocation_zip_code_prefix,
                     geolocation_lat,
                     geolocation_lng
        ) AS prev_state,
        LAG(geolocation_city) OVER (
            ORDER BY geolocation_state,
                     geolocation_city,
                     geolocation_zip_code_prefix,
                     geolocation_lat,
                     geolocation_lng
        ) AS prev_city,
        LAG(geolocation_lat) OVER (
            ORDER BY geolocation_state,
                     geolocation_city,
                     geolocation_zip_code_prefix,
                     geolocation_lat,
                     geolocation_lng
        ) AS prev_lat,
        LAG(geolocation_lng) OVER (
            ORDER BY geolocation_state,
                     geolocation_city,
                     geolocation_zip_code_prefix,
                     geolocation_lat,
                     geolocation_lng
        ) AS prev_lng
    FROM
        olist_geolocation
),
distances AS (
    SELECT
        prev_city  AS previous_city,
        prev_state AS previous_state,
        geolocation_city  AS current_city,
        geolocation_state AS current_state,
        -- Euclidean distance on (lat,lng) in degrees
        SQRT(
            (geolocation_lat - prev_lat) * (geolocation_lat - prev_lat) +
            (geolocation_lng - prev_lng) * (geolocation_lng - prev_lng)
        ) AS distance_diff
    FROM
        ordered
    WHERE
        prev_lat IS NOT NULL
)
SELECT
    previous_city,
    previous_state,
    current_city,
    current_state,
    distance_diff
FROM
    distances
ORDER BY
    distance_diff DESC
LIMIT 1;