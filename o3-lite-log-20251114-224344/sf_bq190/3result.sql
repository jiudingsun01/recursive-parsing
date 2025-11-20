WITH filtered AS (
    /* Users who signed up between 2019-01-01 and 2022-04-30 (inclusive) */
    SELECT
        "gender",
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE TO_TIMESTAMP("created_at" / 1000000) BETWEEN '2019-01-01' AND '2022-04-30 23:59:59'
          AND "gender" IS NOT NULL
),
min_max AS (
    /* Minimum and maximum ages for each gender */
    SELECT
        "gender",
        MIN("age") AS min_age,
        MAX("age") AS max_age
    FROM filtered
    GROUP BY "gender"
),
min_age_count AS (
    /* How many users are at the minimum age for each gender */
    SELECT
        f."gender",
        COUNT(*) AS min_age_user_count
    FROM filtered f
    JOIN min_max m
      ON f."gender" = m."gender"
     AND f."age"    = m.min_age
    GROUP BY f."gender"
),
max_age_count AS (
    /* How many users are at the maximum age for each gender */
    SELECT
        f."gender",
        COUNT(*) AS max_age_user_count
    FROM filtered f
    JOIN min_max m
      ON f."gender" = m."gender"
     AND f."age"    = m.max_age
    GROUP BY f."gender"
)
SELECT
    m."gender",
    m.min_age,
    mc.min_age_user_count,
    m.max_age,
    xc.max_age_user_count
FROM min_max        m
JOIN min_age_count  mc ON m."gender" = mc."gender"
JOIN max_age_count  xc ON m."gender" = xc."gender"
ORDER BY m."gender";