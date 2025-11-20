WITH filtered_users AS (                       -- users who signed up between 2019-01-01 and 2022-04-30
    SELECT
        "id",
        "gender",
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE CAST(TO_TIMESTAMP_LTZ("created_at" / 1000000) AS DATE)
          BETWEEN '2019-01-01' AND '2022-04-30'
      AND "gender" IN ('M', 'F')               -- keep only Male and Female
),
min_max_age AS (                               -- minimum and maximum age for each gender
    SELECT
        "gender",
        MIN("age") AS "min_age",
        MAX("age") AS "max_age"
    FROM filtered_users
    GROUP BY "gender"
),
youngest_oldest_users AS (                     -- users whose age equals the min or max for their gender
    SELECT
        f."gender",
        CASE
            WHEN f."age" = m."min_age" THEN 'Youngest'
            WHEN f."age" = m."max_age" THEN 'Oldest'
        END AS "age_category",
        f."age" AS "age_value"
    FROM filtered_users f
    JOIN min_max_age m
      ON f."gender" = m."gender"
     AND (f."age" = m."min_age" OR f."age" = m."max_age")
)
SELECT
    "gender",
    "age_category",
    "age_value",
    COUNT(*) AS "user_count"                   -- number of users at the youngest / oldest age
FROM youngest_oldest_users
GROUP BY
    "gender",
    "age_category",
    "age_value"
ORDER BY
    "gender",
    "age_category";