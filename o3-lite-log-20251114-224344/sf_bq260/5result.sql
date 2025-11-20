WITH filtered_users AS (
    SELECT 
        "id",
        "gender",
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE 
          TO_TIMESTAMP_LTZ("created_at" / 1000000) 
              BETWEEN '2019-01-01' AND '2022-04-30 23:59:59'
      AND "gender" IS NOT NULL
      AND "age" IS NOT NULL
),
age_extremes AS (
    SELECT
        "gender",
        MIN("age") AS youngest_age,
        MAX("age") AS oldest_age
    FROM filtered_users
    GROUP BY "gender"
),
age_counts AS (
    SELECT
        ae."gender",
        ae.youngest_age,
        ae.oldest_age,
        SUM(CASE WHEN fu."age" = ae.youngest_age THEN 1 ELSE 0 END) AS youngest_user_count,
        SUM(CASE WHEN fu."age" = ae.oldest_age  THEN 1 ELSE 0 END) AS oldest_user_count
    FROM age_extremes ae
    JOIN filtered_users fu
      ON fu."gender" = ae."gender"
    GROUP BY 
        ae."gender",
        ae.youngest_age,
        ae.oldest_age
)
SELECT
    "gender",
    youngest_age,
    youngest_user_count,
    oldest_age,
    oldest_user_count
FROM age_counts
ORDER BY "gender";