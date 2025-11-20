WITH monthly_rentals AS (
    /* 1.  Count rentals per store, per year, per month */
    SELECT
        s.store_id,
        CAST(strftime('%Y', r."rental_date") AS INTEGER)   AS year,
        CAST(strftime('%m', r."rental_date") AS INTEGER)   AS month,
        COUNT(*)                                           AS total_rentals
    FROM       rental  AS r
    JOIN       staff   AS s   ON r."staff_id" = s."staff_id"   -- staff who created the rental
    GROUP BY   s.store_id,
               year,
               month
),
ranked AS (
    /* 2.  Rank months within each store by number of rentals (highest first) */
    SELECT
        store_id,
        year,
        month,
        total_rentals,
        ROW_NUMBER() OVER (
            PARTITION BY store_id
            ORDER BY total_rentals DESC, year ASC, month ASC   -- tie-breaker: earlier date first
        ) AS rn
    FROM monthly_rentals
)
SELECT
    store_id,
    year,
    month,
    total_rentals
FROM   ranked
WHERE  rn = 1                -- 3. keep only the top month per store
ORDER BY store_id;