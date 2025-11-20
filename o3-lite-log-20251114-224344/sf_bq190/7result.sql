WITH filtered_users AS (
    /* Users who signed up between 2019-01-01 and 2022-04-30            */
    SELECT 
        "gender",
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE 
        TO_DATE(TO_TIMESTAMP_NTZ("created_at" / 1000000)) BETWEEN '2019-01-01' AND '2022-04-30'
        AND "gender" IN ('M','F')          -- keep only male & female
),
age_extremes AS (
    /* Youngest and oldest ages for each gender                         */
    SELECT
        "gender",
        MIN("age") AS min_age,
        MAX("age") AS max_age
    FROM filtered_users
    GROUP BY "gender"
),
youngest_oldest_counts AS (
    /* Count how many users fall into the youngest and oldest ages      */
    SELECT
        f."gender",
        'Youngest'      AS age_group,
        e.min_age       AS age,
        COUNT(*)        AS user_count
    FROM filtered_users f
    JOIN age_extremes  e
          ON f."gender" = e."gender"
         AND f."age"    = e.min_age
    GROUP BY f."gender", e.min_age

    UNION ALL

    SELECT
        f."gender",
        'Oldest'        AS age_group,
        e.max_age       AS age,
        COUNT(*)        AS user_count
    FROM filtered_users f
    JOIN age_extremes  e
          ON f."gender" = e."gender"
         AND f."age"    = e.max_age
    GROUP BY f."gender", e.max_age
)
SELECT 
    "gender",
    age_group,
    age,
    user_count
FROM youngest_oldest_counts
ORDER BY "gender", age_group;