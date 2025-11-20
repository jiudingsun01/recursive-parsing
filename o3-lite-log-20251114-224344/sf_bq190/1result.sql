WITH filtered_users AS (
    /* Users who signed up between 2019-01-01 and 2022-04-30 */
    SELECT
        "gender",
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.USERS
    WHERE TO_TIMESTAMP_NTZ("created_at" / 1000000) BETWEEN '2019-01-01' AND '2022-04-30'
      AND "gender" IN ('M','F')          -- keep only male and female
),
age_extremes AS (
    /* Minimum and maximum ages per gender */
    SELECT
        "gender",
        MIN("age") AS min_age,
        MAX("age") AS max_age
    FROM filtered_users
    GROUP BY "gender"
),
age_counts AS (
    /* Count users who are at the min or max age per gender */
    SELECT
        f."gender",
        SUM(CASE WHEN f."age" = e.min_age THEN 1 ELSE 0 END) AS min_age_user_count,
        SUM(CASE WHEN f."age" = e.max_age THEN 1 ELSE 0 END) AS max_age_user_count
    FROM filtered_users f
    JOIN age_extremes e
      ON f."gender" = e."gender"
    GROUP BY f."gender"
)
SELECT
    e."gender",
    e.min_age,
    c.min_age_user_count,
    e.max_age,
    c.max_age_user_count
FROM age_extremes e
JOIN age_counts c
  ON e."gender" = c."gender"
ORDER BY e."gender";