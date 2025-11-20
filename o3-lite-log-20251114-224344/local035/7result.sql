WITH ordered AS (
    SELECT
        geolocation_state,
        geolocation_city,
        geolocation_zip_code_prefix,
        geolocation_lat  AS lat,
        geolocation_lng  AS lng,
        LAG(geolocation_state) OVER (
            ORDER BY geolocation_state,
                     geolocation_city,
                     geolocation_zip_code_prefix,
                     geolocation_lat,
                     geolocation_lng)  AS prev_state,
        LAG(geolocation_city)  OVER (
            ORDER BY geolocation_state,
                     geolocation_city,
                     geolocation_zip_code_prefix,
                     geolocation_lat,
                     geolocation_lng)  AS prev_city,
        LAG(geolocation_lat)   OVER (
            ORDER BY geolocation_state,
                     geolocation_city,
                     geolocation_zip_code_prefix,
                     geolocation_lat,
                     geolocation_lng)  AS prev_lat,
        LAG(geolocation_lng)   OVER (
            ORDER BY geolocation_state,
                     geolocation_city,
                     geolocation_zip_code_prefix,
                     geolocation_lat,
                     geolocation_lng)  AS prev_lng
    FROM olist_geolocation
    WHERE geolocation_lat IS NOT NULL
      AND geolocation_lng IS NOT NULL
),
distances AS (
    SELECT
        prev_city        AS city_previous,
        geolocation_city AS city_current,
        6371.0 * 2 * 
        ASIN(
            SQRT(
                  POWER(SIN( ((lat - prev_lat) * 3.141592653589793 / 180.0) / 2), 2)
                + COS(prev_lat * 3.141592653589793 / 180.0)
                * COS(lat      * 3.141592653589793 / 180.0)
                * POWER(SIN( ((lng - prev_lng) * 3.141592653589793 / 180.0) / 2), 2)
            )
        )               AS distance_km
    FROM ordered
    WHERE prev_lat IS NOT NULL
)
SELECT
    city_previous AS city1,
    city_current  AS city2,
    ROUND(distance_km, 4) AS max_distance_km
FROM distances
ORDER BY distance_km DESC
LIMIT 1;