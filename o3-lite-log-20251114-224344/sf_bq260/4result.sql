/*  Youngest vs Oldest users by gender (Jan 1 2019 – Apr 30 2022) */

WITH "FILTERED_USERS" AS (      -- users created in the requested period
    SELECT
        "gender",
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE TO_DATE(TO_TIMESTAMP("created_at" / 1000000)) BETWEEN '2019-01-01' AND '2022-04-30'
      AND "gender" IS NOT NULL
      AND "age"    IS NOT NULL
),
"AGE_LIMITS" AS (               -- youngest & oldest age per gender
    SELECT
        "gender",
        MIN("age") AS "youngest_age",
        MAX("age") AS "oldest_age"
    FROM "FILTERED_USERS"
    GROUP BY "gender"
),
"YOUNGEST_CNT" AS (             -- count of users at youngest age per gender
    SELECT
        f."gender",
        'youngest'                     AS "age_group",
        a."youngest_age"               AS "age",
        COUNT(*)                       AS "user_count"
    FROM "FILTERED_USERS" f
    JOIN "AGE_LIMITS" a
      ON f."gender" = a."gender"
     AND f."age"    = a."youngest_age"
    GROUP BY
        f."gender",
        a."youngest_age"
),
"OLDEST_CNT" AS (               -- count of users at oldest age per gender
    SELECT
        f."gender",
        'oldest'                      AS "age_group",
        a."oldest_age"                AS "age",
        COUNT(*)                      AS "user_count"
    FROM "FILTERED_USERS" f
    JOIN "AGE_LIMITS" a
      ON f."gender" = a."gender"
     AND f."age"    = a."oldest_age"
    GROUP BY
        f."gender",
        a."oldest_age"
)

SELECT *
FROM (
    SELECT * FROM "YOUNGEST_CNT"
    UNION ALL
    SELECT * FROM "OLDEST_CNT"
)
ORDER BY
    "gender",
    "age_group";