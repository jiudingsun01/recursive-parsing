WITH filtered_users AS (
    -- Keep only users who signed up between 2019-01-01 and 2022-04-30 (inclusive)
    SELECT 
        "gender",
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.USERS
    WHERE 
        CAST(TO_TIMESTAMP("created_at" / 1000000) AS DATE) BETWEEN '2019-01-01' AND '2022-04-30'
        AND "gender" IN ('M','F')          -- keep male and female only
), age_bounds AS (
    -- For each gender, find the minimum (youngest) and maximum (oldest) ages
    SELECT 
        "gender",
        MIN("age") AS min_age,
        MAX("age") AS max_age
    FROM filtered_users
    GROUP BY "gender"
), youngest AS (
    -- Count users who are the youngest per gender
    SELECT
        f."gender",
        'youngest'                AS age_group,
        a.min_age                 AS age,
        COUNT(*)                  AS user_count
    FROM filtered_users f
    JOIN age_bounds a
      ON f."gender" = a."gender"
     AND f."age"    = a.min_age
    GROUP BY 
        f."gender",
        a.min_age
), oldest AS (
    -- Count users who are the oldest per gender
    SELECT
        f."gender",
        'oldest'                  AS age_group,
        a.max_age                 AS age,
        COUNT(*)                  AS user_count
    FROM filtered_users f
    JOIN age_bounds a
      ON f."gender" = a."gender"
     AND f."age"    = a.max_age
    GROUP BY 
        f."gender",
        a.max_age
)
-- Combine youngest and oldest results
SELECT 
    "gender",
    age_group,
    age,
    user_count
FROM youngest
UNION ALL
SELECT 
    "gender",
    age_group,
    age,
    user_count
FROM oldest
ORDER BY 
    "gender",
    age_group;