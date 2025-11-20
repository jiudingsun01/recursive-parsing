WITH ordered AS (
    SELECT
        geolocation_city,
        geolocation_state,
        geolocation_lat,
        geolocation_lng,
        ROW_NUMBER() OVER (ORDER BY 
                             geolocation_state,
                             geolocation_city,
                             geolocation_zip_code_prefix,
                             geolocation_lat,
                             geolocation_lng) AS rn
    FROM olist_geolocation
),
pairwise AS (
    SELECT
        o.rn                                         AS curr_rn,
        p.geolocation_city                           AS prev_city,
        p.geolocation_state                          AS prev_state,
        p.geolocation_lat                            AS prev_lat,
        p.geolocation_lng                            AS prev_lng,
        o.geolocation_city                           AS curr_city,
        o.geolocation_state                          AS curr_state,
        o.geolocation_lat                            AS curr_lat,
        o.geolocation_lng                            AS curr_lng,
        ((o.geolocation_lat - p.geolocation_lat) * (o.geolocation_lat - p.geolocation_lat) +
         (o.geolocation_lng - p.geolocation_lng) * (o.geolocation_lng - p.geolocation_lng)
        )                                            AS dist_sq
    FROM ordered o
    JOIN ordered p
      ON o.rn = p.rn + 1      -- pair each row with its immediate predecessor
)
SELECT
    prev_city      AS previous_city,
    prev_state     AS previous_state,
    curr_city      AS current_city,
    curr_state     AS current_state,
    ROUND(SQRT(dist_sq), 4) AS distance_between_cities
FROM pairwise
ORDER BY dist_sq DESC
LIMIT 1;