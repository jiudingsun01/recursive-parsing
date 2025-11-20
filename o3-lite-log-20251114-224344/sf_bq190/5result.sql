/*  Youngest and Oldest Users (per Gender) who signed-up between
    2019-01-01 and 2022-04-30                                          */

WITH filtered_users AS (
    SELECT
        "id",
        "gender",
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.USERS
    WHERE DATE( TO_TIMESTAMP_LTZ("created_at" / 1000000) )
          BETWEEN '2019-01-01' AND '2022-04-30'
      AND "gender" IN ('M','F')
),

age_bounds AS (          -- minimum and maximum age for each gender
    SELECT
        "gender",
        MIN("age") AS min_age,
        MAX("age") AS max_age
    FROM filtered_users
    GROUP BY "gender"
),

youngest_oldest_users AS (   -- users whose age equals the min or max for their gender
    SELECT
        u."gender",
        CASE
            WHEN u."age" = b.min_age THEN 'Youngest'
            WHEN u."age" = b.max_age THEN 'Oldest'
        END AS age_group,
        u."age"
    FROM filtered_users u
    JOIN age_bounds b
      ON u."gender" = b."gender"
     AND (u."age" = b.min_age OR u."age" = b.max_age)
)

/*  Final result: for each gender, show the min/max age and
    how many users fall into those respective age groups       */
SELECT
    "gender",
    age_group,
    "age"        AS age_value,
    COUNT(*)     AS user_count
FROM youngest_oldest_users
GROUP BY
    "gender",
    age_group,
    "age"
ORDER BY
    "gender",
    age_group;