WITH ordered AS (
    SELECT
        geolocation_state,
        geolocation_city,
        geolocation_zip_code_prefix,
        geolocation_lat,
        geolocation_lng,
        LAG(geolocation_state) OVER (
            ORDER BY
                geolocation_state,
                geolocation_city,
                geolocation_zip_code_prefix,
                geolocation_lat,
                geolocation_lng
        ) AS prev_state,
        LAG(geolocation_city) OVER (
            ORDER BY
                geolocation_state,
                geolocation_city,
                geolocation_zip_code_prefix,
                geolocation_lat,
                geolocation_lng
        ) AS prev_city,
        LAG(geolocation_zip_code_prefix) OVER (
            ORDER BY
                geolocation_state,
                geolocation_city,
                geolocation_zip_code_prefix,
                geolocation_lat,
                geolocation_lng
        ) AS prev_zip,
        LAG(geolocation_lat) OVER (
            ORDER BY
                geolocation_state,
                geolocation_city,
                geolocation_zip_code_prefix,
                geolocation_lat,
                geolocation_lng
        ) AS prev_lat,
        LAG(geolocation_lng) OVER (
            ORDER BY
                geolocation_state,
                geolocation_city,
                geolocation_zip_code_prefix,
                geolocation_lat,
                geolocation_lng
        ) AS prev_lng
    FROM olist_geolocation
),
distances AS (
    SELECT
        prev_state,
        prev_city,
        prev_zip,
        prev_lat,
        prev_lng,
        geolocation_state  AS curr_state,
        geolocation_city   AS curr_city,
        geolocation_zip_code_prefix AS curr_zip,
        geolocation_lat    AS curr_lat,
        geolocation_lng    AS curr_lng,
        -- Euclidean distance in degree space
        SQRT(
            (geolocation_lat - prev_lat)*(geolocation_lat - prev_lat) +
            (geolocation_lng - prev_lng)*(geolocation_lng - prev_lng)
        ) AS distance_between_cities
    FROM ordered
    WHERE prev_lat IS NOT NULL
)
SELECT
    prev_state,
    prev_city,
    prev_zip,
    prev_lat,
    prev_lng,
    curr_state,
    curr_city,
    curr_zip,
    curr_lat,
    curr_lng,
    distance_between_cities
FROM distances
ORDER BY distance_between_cities DESC
LIMIT 1;