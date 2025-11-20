WITH ordered AS (
    SELECT
        geolocation_city                                   AS city,
        geolocation_state                                  AS state,
        geolocation_lat                                    AS lat,
        geolocation_lng                                    AS lng,
        LAG(geolocation_city)  OVER (
            ORDER BY geolocation_state,
                     geolocation_city,
                     geolocation_zip_code_prefix,
                     geolocation_lat,
                     geolocation_lng)                      AS prev_city,
        LAG(geolocation_state) OVER (
            ORDER BY geolocation_state,
                     geolocation_city,
                     geolocation_zip_code_prefix,
                     geolocation_lat,
                     geolocation_lng)                      AS prev_state,
        LAG(geolocation_lat)   OVER (
            ORDER BY geolocation_state,
                     geolocation_city,
                     geolocation_zip_code_prefix,
                     geolocation_lat,
                     geolocation_lng)                      AS prev_lat,
        LAG(geolocation_lng)   OVER (
            ORDER BY geolocation_state,
                     geolocation_city,
                     geolocation_zip_code_prefix,
                     geolocation_lat,
                     geolocation_lng)                      AS prev_lng
    FROM olist_geolocation
),
distances AS (
    SELECT
        prev_city  AS city1,
        prev_state AS state1,
        city       AS city2,
        state      AS state2,

        /* Haversine distance in kilometres */
        2 * 6371.0 * 
        ASIN(
             MIN(1.0,
                 sqrt(
                     pow(sin( ((lat - prev_lat) * 3.141592653589793 / 180.0) / 2), 2) +
                     cos(lat  * 3.141592653589793 / 180.0) *
                     cos(prev_lat * 3.141592653589793 / 180.0) *
                     pow(sin( ((lng - prev_lng) * 3.141592653589793 / 180.0) / 2), 2)
                 )
             )
        )                                                AS distance_km
    FROM ordered
    WHERE prev_lat IS NOT NULL
)
SELECT 
    city1  AS previous_city,
    state1 AS previous_state,
    city2  AS current_city,
    state2 AS current_state,
    ROUND(distance_km, 4) AS max_distance_km
FROM distances
ORDER BY distance_km DESC
LIMIT 1;