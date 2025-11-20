WITH monthly_counts AS (
    /* 1. Count rentals per store, year and month */
    SELECT
        s.store_id                                       AS store_id,
        CAST(strftime('%Y', r.rental_date) AS INTEGER)   AS year,
        CAST(strftime('%m', r.rental_date) AS INTEGER)   AS month,
        COUNT(*)                                         AS total_rentals
    FROM rental  r
    JOIN staff   s ON s.staff_id = r.staff_id           -- link each rental to the store via the staff member
    GROUP BY
        s.store_id,
        year,
        month
),
ranked_months AS (
    /* 2. Rank months per store by rental volume (highest first; tie-breaker: earliest year-month) */
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY store_id
            ORDER BY total_rentals DESC, year ASC, month ASC
        ) AS rn
    FROM monthly_counts
)
SELECT
    store_id,
    year,
    month,
    total_rentals
FROM ranked_months
WHERE rn = 1                    -- keep only the month with the highest rentals per store
ORDER BY store_id;