WITH filtered_users AS (
    /* users created between 1-Jan-2019 and 30-Apr-2022 */
    SELECT
        "id",
        "gender",
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE TO_DATE(TO_TIMESTAMP_NTZ("created_at" / 1000000)) 
          BETWEEN '2019-01-01' AND '2022-04-30'
),
age_extremes AS (
    /* youngest and oldest age for each gender */
    SELECT
        "gender",
        MIN("age") AS youngest_age,
        MAX("age") AS oldest_age
    FROM filtered_users
    GROUP BY "gender"
),
extreme_users AS (
    /* keep only users at the youngest or oldest age for their gender */
    SELECT
        f."gender",
        CASE 
            WHEN f."age" = a.youngest_age THEN 'Youngest'
            WHEN f."age" = a.oldest_age  THEN 'Oldest'
        END AS age_type
    FROM filtered_users f
    JOIN age_extremes a
      ON f."gender" = a."gender"
     AND (f."age" = a.youngest_age OR f."age" = a.oldest_age)
)
SELECT
    "gender",
    age_type,
    COUNT(*) AS user_count
FROM extreme_users
GROUP BY
    "gender",
    age_type
ORDER BY
    "gender",
    age_type;