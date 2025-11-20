WITH filtered_users AS (
    SELECT 
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE 
        TO_TIMESTAMP("created_at" / 1000000) >= '2019-01-01'
        AND TO_TIMESTAMP("created_at" / 1000000) <= '2022-04-30 23:59:59'
), 
age_bounds AS (
    SELECT 
        MAX("age") AS max_age,
        MIN("age") AS min_age
    FROM filtered_users
), 
age_counts AS (
    SELECT 
        SUM(CASE WHEN fu."age" = ab.max_age THEN 1 ELSE 0 END) AS oldest_count,
        SUM(CASE WHEN fu."age" = ab.min_age THEN 1 ELSE 0 END) AS youngest_count
    FROM filtered_users fu
    CROSS JOIN age_bounds ab
)
SELECT 
    oldest_count - youngest_count AS "difference_in_number"
FROM age_counts;