WITH filtered_users AS (
    /* Users created between 2019-01-01 (00:00:00) and 2022-04-30 (23:59:59) */
    SELECT 
        "gender",
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE "created_at" BETWEEN 1546300800000000                -- 2019-01-01 00:00:00 UTC
                           AND 1651363199000000                -- 2022-04-30 23:59:59 UTC
      AND "gender" IS NOT NULL
      AND "age"    IS NOT NULL
), 
age_bounds AS (
    /* Youngest and oldest age per gender */
    SELECT
        "gender",
        MIN("age") AS youngest_age,
        MAX("age") AS oldest_age
    FROM filtered_users
    GROUP BY "gender"
), 
youngest_ct AS (
    SELECT
        f."gender",
        'Youngest'                AS age_type,
        a.youngest_age            AS age,
        COUNT(*)                  AS user_count
    FROM age_bounds a
    JOIN filtered_users f
          ON f."gender" = a."gender"
         AND f."age"    = a.youngest_age
    GROUP BY f."gender", a.youngest_age
), 
oldest_ct AS (
    SELECT
        f."gender",
        'Oldest'                  AS age_type,
        a.oldest_age              AS age,
        COUNT(*)                  AS user_count
    FROM age_bounds a
    JOIN filtered_users f
          ON f."gender" = a."gender"
         AND f."age"    = a.oldest_age
    GROUP BY f."gender", a.oldest_age
)
SELECT *
FROM youngest_ct
UNION ALL
SELECT *
FROM oldest_ct
ORDER BY "gender", age_type;