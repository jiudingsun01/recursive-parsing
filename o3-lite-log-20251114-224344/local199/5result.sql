WITH monthly_rentals AS (
    /* 1.  Count rentals per store, per year & month (based on the staff who created them) */
    SELECT
        s.store_id,
        CAST(strftime('%Y', r."rental_date") AS INTEGER)  AS year,
        CAST(strftime('%m', r."rental_date") AS INTEGER)  AS month,
        COUNT(*) AS total_rentals
    FROM rental            AS r
    JOIN staff             AS s ON r.staff_id = s.staff_id   -- staff that created the rental
    GROUP BY
        s.store_id,
        year,
        month
),
max_per_store AS (
    /* 2.  Find the maximum monthly rentals for each store */
    SELECT
        store_id,
        MAX(total_rentals) AS max_rentals
    FROM monthly_rentals
    GROUP BY store_id
)
SELECT
    m.store_id,
    m.year,
    m.month,
    m.total_rentals
FROM
    monthly_rentals AS m
JOIN
    max_per_store  AS x
      ON  m.store_id      = x.store_id
      AND m.total_rentals = x.max_rentals   -- keep only month(s) with highest rentals
ORDER BY
    m.store_id,
    m.year,
    m.month;