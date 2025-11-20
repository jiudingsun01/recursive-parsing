WITH filtered AS (
    /* Users who signed up between 2019-01-01 and 2022-04-30 (inclusive)
       Consider only Male (M) and Female (F) users                                   */
    SELECT
        "id",
        "gender",
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE TO_TIMESTAMP_NTZ("created_at" / 1000000) BETWEEN '2019-01-01' AND '2022-04-30 23:59:59'
      AND "gender" IN ('M','F')
),
/* Determine youngest (min) and oldest (max) ages for each gender                   */
age_extremes AS (
    SELECT
        "gender",
        MIN("age") AS min_age,
        MAX("age") AS max_age
    FROM filtered
    GROUP BY "gender"
)
/* Combine extremes with counts of users who have those exact ages                  */
SELECT
    a."gender",
    a.min_age,
    COUNT_IF(f."age" = a.min_age) AS min_age_user_count,
    a.max_age,
    COUNT_IF(f."age" = a.max_age) AS max_age_user_count
FROM age_extremes a
JOIN filtered f
  ON f."gender" = a."gender"
GROUP BY
    a."gender",
    a.min_age,
    a.max_age
ORDER BY
    a."gender";