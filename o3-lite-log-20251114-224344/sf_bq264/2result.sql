WITH filtered_users AS (
    /* Users registered between 2019-01-01 and 2022-04-30 (dates stored in µs since epoch) */
    SELECT
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE TO_DATE(TO_TIMESTAMP_NTZ("created_at" / 1000000)) 
          BETWEEN '2019-01-01' AND '2022-04-30'
),
age_extremes AS (
    /* Identify youngest (minimum age) and oldest (maximum age) in the filtered set */
    SELECT 
        MIN("age") AS youngest_age,
        MAX("age") AS oldest_age
    FROM filtered_users
),
age_counts AS (
    /* Count users having the youngest and the oldest ages */
    SELECT
        SUM(CASE WHEN fu."age" = ae.youngest_age THEN 1 ELSE 0 END) AS youngest_count,
        SUM(CASE WHEN fu."age" = ae.oldest_age   THEN 1 ELSE 0 END) AS oldest_count
    FROM filtered_users fu
    CROSS JOIN age_extremes ae
)
SELECT
    youngest_count,
    oldest_count,
    ABS(oldest_count - youngest_count) AS difference_in_count
FROM age_counts;