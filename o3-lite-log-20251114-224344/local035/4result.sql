WITH ordered AS (
    SELECT
        geolocation_state,
        geolocation_city,
        geolocation_zip_code_prefix,
        geolocation_lat,
        geolocation_lng,
        ROW_NUMBER() OVER (
            ORDER BY geolocation_state,
                     geolocation_city,
                     geolocation_zip_code_prefix,
                     geolocation_lat,
                     geolocation_lng
        ) AS rn
    FROM olist_geolocation
),
pairwise AS (
    SELECT
        o_prev.geolocation_city  AS previous_city,
        o_prev.geolocation_state AS previous_state,
        o_prev.geolocation_lat   AS prev_lat,
        o_prev.geolocation_lng   AS prev_lng,

        o_curr.geolocation_city  AS current_city,
        o_curr.geolocation_state AS current_state,
        o_curr.geolocation_lat   AS curr_lat,
        o_curr.geolocation_lng   AS curr_lng,

        -- Euclidean distance between the two points
        SQRT(
            (o_curr.geolocation_lat - o_prev.geolocation_lat) * 
            (o_curr.geolocation_lat - o_prev.geolocation_lat) +
            (o_curr.geolocation_lng - o_prev.geolocation_lng) * 
            (o_curr.geolocation_lng - o_prev.geolocation_lng)
        ) AS distance
    FROM ordered o_curr
    JOIN ordered o_prev
      ON o_curr.rn = o_prev.rn + 1        -- immediate predecessor
)
SELECT 
    previous_city,
    current_city,
    distance
FROM pairwise
ORDER BY distance DESC
LIMIT 1;