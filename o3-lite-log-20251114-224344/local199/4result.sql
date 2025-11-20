WITH monthly_rentals AS (
    /* 1.  Count rentals for each store per year & month */
    SELECT
        s.store_id                                 AS store_id,
        strftime('%Y', r.rental_date)              AS year,
        strftime('%m', r.rental_date)              AS month,
        COUNT(*)                                   AS total_rentals
    FROM rental  r
    JOIN staff   s ON r.staff_id = s.staff_id      -- identify which store the staff belongs to
    GROUP BY
        s.store_id,
        strftime('%Y', r.rental_date),
        strftime('%m', r.rental_date)
),
ranked AS (
    /* 2.  Rank months inside each store by total rentals (highest first) */
    SELECT
        store_id,
        year,
        month,
        total_rentals,
        RANK() OVER (PARTITION BY store_id ORDER BY total_rentals DESC) AS rnk
    FROM monthly_rentals
)
SELECT
    store_id,
    year,
    month,
    total_rentals
FROM ranked
WHERE rnk = 1                 -- keep only the month(s) with highest rentals for each store
ORDER BY store_id;