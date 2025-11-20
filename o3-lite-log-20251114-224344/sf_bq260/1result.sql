/* Youngest and oldest user counts per gender between 2019-01-01 and 2022-04-30 */

WITH filtered_users AS (
    SELECT
        "gender",
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE."USERS"
    WHERE "gender" IS NOT NULL
      AND "age"    IS NOT NULL
      AND TO_DATE( TO_TIMESTAMP_NTZ("created_at" / 1000000) ) 
          BETWEEN '2019-01-01' AND '2022-04-30'
),
age_bounds AS (
    /* minimum and maximum ages for every gender */
    SELECT
        "gender",
        MIN("age") AS min_age,
        MAX("age") AS max_age
    FROM filtered_users
    GROUP BY "gender"
),
youngest_counts AS (
    SELECT
        f."gender",
        'Youngest'        AS age_type,
        a.min_age         AS age,
        COUNT(*)          AS user_count
    FROM filtered_users f
    JOIN age_bounds   a
      ON f."gender" = a."gender"
     AND f."age"    = a.min_age
    GROUP BY f."gender", a.min_age
),
oldest_counts AS (
    SELECT
        f."gender",
        'Oldest'          AS age_type,
        a.max_age         AS age,
        COUNT(*)          AS user_count
    FROM filtered_users f
    JOIN age_bounds   a
      ON f."gender" = a."gender"
     AND f."age"    = a.max_age
    GROUP BY f."gender", a.max_age
)
SELECT
    "gender",
    age_type,
    age,
    user_count
FROM youngest_counts
UNION ALL
SELECT
    "gender",
    age_type,
    age,
    user_count
FROM oldest_counts
ORDER BY
    "gender",
    CASE age_type WHEN 'Youngest' THEN 1 ELSE 2 END;