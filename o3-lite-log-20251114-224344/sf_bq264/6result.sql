WITH filtered_users AS (
    SELECT 
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.USERS
    WHERE TO_TIMESTAMP("created_at" / 1000000) 
          BETWEEN '2019-01-01' AND '2022-04-30'
),
age_extremes AS (
    SELECT 
        MIN("age") AS youngest_age,
        MAX("age") AS oldest_age
    FROM filtered_users
),
age_counts AS (
    SELECT
        COUNT(CASE WHEN fu."age" = ae.oldest_age   THEN 1 END) AS oldest_users_count,
        COUNT(CASE WHEN fu."age" = ae.youngest_age THEN 1 END) AS youngest_users_count
    FROM filtered_users fu
    CROSS JOIN age_extremes ae
)
SELECT 
    ABS(oldest_users_count - youngest_users_count) AS "DIFFERENCE_IN_COUNT"
FROM age_counts;