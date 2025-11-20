WITH age_base AS (
    /* 1.  Calculate each user’s current age (in years) */
    SELECT
        user_id,
        CAST( (julianday('now') - julianday(birth_date)) / 365.25 AS INTEGER ) AS age
    FROM mst_users
    WHERE birth_date IS NOT NULL
      AND birth_date <> ''
),
age_tally AS (
    /* 2.  Convert ages to the required age-band labels and count users in each band */
    SELECT
        CASE
            WHEN age BETWEEN 20 AND 29 THEN '20s'
            WHEN age BETWEEN 30 AND 39 THEN '30s'
            WHEN age BETWEEN 40 AND 49 THEN '40s'
            WHEN age BETWEEN 50 AND 59 THEN '50s'
            ELSE 'others'
        END AS age_category,
        COUNT(*) AS cnt
    FROM age_base
    GROUP BY age_category
),
age_categories AS (
    /* 3.  Ensure all five categories appear even if the count is zero */
    SELECT '20s'   AS age_category, 1 AS ord UNION ALL
    SELECT '30s', 2 UNION ALL
    SELECT '40s', 3 UNION ALL
    SELECT '50s', 4 UNION ALL
    SELECT 'others', 5
)
SELECT
    ac.age_category,
    COALESCE(at.cnt, 0) AS user_count
FROM age_categories ac
LEFT JOIN age_tally at
       ON ac.age_category = at.age_category
ORDER BY ac.ord;