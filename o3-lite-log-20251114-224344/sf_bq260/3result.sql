WITH filtered_users AS (
    /* 1. keep only users whose account was created between 2019-01-01 and 2022-04-30 (inclusive) */
    SELECT 
        "id",
        "gender",
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.USERS
    WHERE 
        "gender" IS NOT NULL
        AND TO_TIMESTAMP("created_at"/1000000) BETWEEN '2019-01-01' AND '2022-04-30 23:59:59'
), 
age_extremes AS (
    /* 2. compute youngest and oldest age per gender */
    SELECT
        "gender",
        MIN("age") AS youngest_age,
        MAX("age") AS oldest_age
    FROM filtered_users
    GROUP BY "gender"
), 
flagged_users AS (
    /* 3. label each user as youngest or oldest (or neither) */
    SELECT 
        f."gender",
        CASE
            WHEN f."age" = a.youngest_age THEN 'Youngest'
            WHEN f."age" = a.oldest_age  THEN 'Oldest'
        END AS age_type
    FROM filtered_users f
    JOIN age_extremes a
      ON f."gender" = a."gender"
    WHERE f."age" IN (a.youngest_age, a.oldest_age)   -- keep only youngest or oldest users
)
SELECT
    "gender",
    age_type,
    COUNT(*) AS user_count
FROM flagged_users
GROUP BY
    "gender",
    age_type
ORDER BY
    "gender",
    age_type;