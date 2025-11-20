/* Youngest and oldest user counts by gender between 2019-01-01 and 2022-04-30 */
WITH filtered_users AS (
    /* keep users created in the required period */
    SELECT 
        "gender",
        "age"
    FROM THELOOK_ECOMMERCE.THELOOK_ECOMMERCE.USERS
    WHERE 
        TO_TIMESTAMP("created_at" / 1000000) >= '2019-01-01'
        AND TO_TIMESTAMP("created_at" / 1000000) <= '2022-04-30 23:59:59.999'
), gender_extremes AS (
    /* find youngest and oldest age for every gender */
    SELECT
        "gender",
        MIN("age") AS youngest_age,
        MAX("age") AS oldest_age
    FROM filtered_users
    GROUP BY "gender"
), youngest_counts AS (
    /* count users at the youngest age for each gender */
    SELECT
        f."gender",
        'Youngest'  AS age_category,
        e.youngest_age AS age,
        COUNT(*)    AS user_count
    FROM filtered_users f
    JOIN gender_extremes e
      ON  f."gender" = e."gender"
      AND f."age"    = e.youngest_age
    GROUP BY
        f."gender", e.youngest_age
), oldest_counts AS (
    /* count users at the oldest age for each gender */
    SELECT
        f."gender",
        'Oldest'    AS age_category,
        e.oldest_age AS age,
        COUNT(*)    AS user_count
    FROM filtered_users f
    JOIN gender_extremes e
      ON  f."gender" = e."gender"
      AND f."age"    = e.oldest_age
    GROUP BY
        f."gender", e.oldest_age
)
SELECT * 
FROM youngest_counts
UNION ALL
SELECT * 
FROM oldest_counts
ORDER BY
    "gender",
    age_category;