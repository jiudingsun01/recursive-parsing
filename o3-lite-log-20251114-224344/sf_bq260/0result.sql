WITH user_filtered AS (
    -- keep users created between 2019-01-01 and 2022-04-30 (inclusive)
    SELECT
        "id",
        "gender",
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE "gender" IS NOT NULL
      AND "age"     IS NOT NULL
      AND TO_DATE( TO_TIMESTAMP_LTZ("created_at" / 1000000) )
            BETWEEN '2019-01-01' AND '2022-04-30'
),
age_extremes AS (
    -- youngest and oldest age per gender
    SELECT
        "gender",
        MIN("age") AS youngest_age,
        MAX("age") AS oldest_age
    FROM user_filtered
    GROUP BY "gender"
)
SELECT
    e."gender",
    e.youngest_age,
    COUNT(CASE WHEN u."age" = e.youngest_age THEN 1 END) AS youngest_user_count,
    e.oldest_age,
    COUNT(CASE WHEN u."age" = e.oldest_age  THEN 1 END) AS oldest_user_count
FROM age_extremes e
JOIN user_filtered u
  ON u."gender" = e."gender"
GROUP BY
    e."gender",
    e.youngest_age,
    e.oldest_age
ORDER BY
    e."gender";