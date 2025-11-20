WITH monthly_rentals AS (
    /* 1.  Count rentals per store, year and month */
    SELECT
        s.store_id                           AS store_id,
        strftime('%Y', r."rental_date")      AS year,
        strftime('%m', r."rental_date")      AS month,
        COUNT(*)                             AS total_rentals
    FROM rental AS r
    JOIN staff  AS s  ON r."staff_id" = s."staff_id"   -- rentals created by the store’s staff
    GROUP BY
        s.store_id,
        year,
        month
),
ranked AS (
    /* 2.  Rank months inside each store by rental count (highest first) */
    SELECT
        store_id,
        year,
        month,
        total_rentals,
        RANK() OVER (PARTITION BY store_id ORDER BY total_rentals DESC) AS rnk
    FROM monthly_rentals
)
/* 3.  Keep only the month(s) with the highest rental count for every store */
SELECT
    store_id,
    year,
    month,
    total_rentals
FROM ranked
WHERE rnk = 1
ORDER BY
    store_id,
    year,
    month;