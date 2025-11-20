WITH users_in_period AS (
    SELECT 
        "age"
    FROM 
        THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE 
        -- "created_at" is stored in micro-seconds since epoch
        TO_TIMESTAMP_NTZ("created_at" / 1000000) 
            BETWEEN '2019-01-01' AND '2022-04-30'
),
age_limits AS (
    SELECT 
        MAX("age") AS max_age,
        MIN("age") AS min_age
    FROM 
        users_in_period
),
age_counts AS (
    SELECT
        SUM(CASE WHEN "age" = (SELECT max_age FROM age_limits) THEN 1 ELSE 0 END) AS oldest_count,
        SUM(CASE WHEN "age" = (SELECT min_age FROM age_limits) THEN 1 ELSE 0 END) AS youngest_count
    FROM 
        users_in_period
)
SELECT 
    oldest_count - youngest_count AS "difference_in_user_counts"
FROM 
    age_counts;