WITH rental_per_month AS (
    /* 1.  Count rentals per store-staff for every year & month */
    SELECT 
        s.store_id,
        CAST(strftime('%Y', r.rental_date) AS INTEGER)  AS year,
        CAST(strftime('%m', r.rental_date) AS INTEGER)  AS month,
        COUNT(*)                                         AS total_rentals
    FROM rental   r
    JOIN staff    s  ON s.staff_id = r.staff_id      -- get the store that each staff member belongs to
    GROUP BY
        s.store_id,
        year,
        month
),
max_per_store AS (
    /* 2.  Find the highest monthly total for each store */
    SELECT 
        store_id,
        MAX(total_rentals) AS max_total
    FROM rental_per_month
    GROUP BY store_id
)
/* 3.  Return the rows that match those maxima (handles ties automatically) */
SELECT 
    rpm.store_id,
    rpm.year,
    rpm.month,
    rpm.total_rentals
FROM rental_per_month rpm
JOIN max_per_store  mps
      ON  rpm.store_id   = mps.store_id
      AND rpm.total_rentals = mps.max_total
ORDER BY
    rpm.store_id,
    rpm.year,
    rpm.month;