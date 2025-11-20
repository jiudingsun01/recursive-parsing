WITH users_filtered AS (
    SELECT "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE TO_DATE(TO_TIMESTAMP("created_at"/1000000)) BETWEEN '2019-01-01' AND '2022-04-30'
),
age_extremes AS (
    SELECT 
        MIN("age") AS youngest_age,
        MAX("age") AS oldest_age
    FROM users_filtered
),
age_counts AS (
    SELECT
        SUM(CASE WHEN uf."age" = ae.youngest_age THEN 1 ELSE 0 END) AS youngest_count,
        SUM(CASE WHEN uf."age" = ae.oldest_age   THEN 1 ELSE 0 END) AS oldest_count
    FROM users_filtered uf
    CROSS JOIN age_extremes ae
)
SELECT 
    ABS(oldest_count - youngest_count) AS "difference_oldest_vs_youngest"
FROM age_counts;