WITH filtered_users AS (
    SELECT 
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE TO_TIMESTAMP_NTZ("created_at" / 1000000) >= '2019-01-01'
      AND TO_TIMESTAMP_NTZ("created_at" / 1000000) <  '2022-05-01'   -- up to 2022-04-30 23:59:59
),
age_extremes AS (
    SELECT 
        MAX("age") AS oldest_age,
        MIN("age") AS youngest_age
    FROM filtered_users
),
age_counts AS (
    SELECT 
        e.oldest_age,
        e.youngest_age,
        (SELECT COUNT(*) FROM filtered_users WHERE "age" = e.oldest_age)     AS oldest_users_count,
        (SELECT COUNT(*) FROM filtered_users WHERE "age" = e.youngest_age)   AS youngest_users_count
    FROM age_extremes e
)
SELECT
    oldest_age,
    oldest_users_count,
    youngest_age,
    youngest_users_count,
    ABS(oldest_users_count - youngest_users_count) AS difference_in_count
FROM age_counts;