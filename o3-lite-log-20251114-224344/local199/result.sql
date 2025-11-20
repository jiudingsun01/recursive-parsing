WITH rental_with_store AS (
    /* link every rental to the store that the creating staff member belongs to */
    SELECT
        s.store_id,
        r.rental_date
    FROM rental  AS r
    JOIN staff   AS s ON r.staff_id = s.staff_id
),
rentals_per_month AS (
    /* count rentals per store, year and month */
    SELECT
        store_id,
        CAST(strftime('%Y', rental_date) AS INTEGER) AS year,
        CAST(strftime('%m', rental_date) AS INTEGER) AS month,
        COUNT(*) AS total_rentals
    FROM rental_with_store
    GROUP BY store_id, year, month
),
ranked AS (
    /* find the month(s) with the highest rentals for each store */
    SELECT
        store_id,
        year,
        month,
        total_rentals,
        RANK() OVER (PARTITION BY store_id ORDER BY total_rentals DESC) AS rk
    FROM rentals_per_month
)
SELECT
    store_id,
    year,
    month,
    total_rentals
FROM ranked
WHERE rk = 1
ORDER BY store_id;