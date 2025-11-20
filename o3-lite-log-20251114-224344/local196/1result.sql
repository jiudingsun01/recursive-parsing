WITH first_payment AS (
    /* 1.  Pick the chronologically-earliest payment for every customer */
    SELECT
        p.customer_id,
        p.payment_id,
        p.rental_id,
        ROW_NUMBER() OVER (
            PARTITION BY p.customer_id
            ORDER BY p.payment_date, p.payment_id
        ) AS rn
    FROM payment AS p
),
first_movie AS (
    /* 2.  Keep only that first payment and find the rating of the film rented */
    SELECT
        fp.customer_id,
        f.rating
    FROM first_payment AS fp
    JOIN rental    AS r ON r.rental_id    = fp.rental_id
    JOIN inventory AS i ON i.inventory_id = r.inventory_id
    JOIN film      AS f ON f.film_id      = i.film_id
    WHERE fp.rn = 1
),
customer_totals AS (
    /* 3.  For every customer calculate total amount paid and total rentals */
    SELECT
        p.customer_id,
        SUM(p.amount)                 AS total_amount,
        COUNT(DISTINCT p.rental_id)   AS total_rentals
    FROM payment AS p
    GROUP BY p.customer_id
),
combined AS (
    /* 4.  Combine the first-movie rating with the customer spending stats */
    SELECT
        fm.rating,
        ct.total_amount,
        (ct.total_rentals - 1) AS subsequent_rentals   -- rentals after the first
    FROM first_movie     AS fm
    JOIN customer_totals AS ct ON ct.customer_id = fm.customer_id
)
/* 5.  Aggregate by rating */
SELECT
    rating,
    ROUND(AVG(total_amount)      , 4) AS avg_total_amount_per_customer,
    ROUND(AVG(subsequent_rentals), 4) AS avg_subsequent_rentals
FROM combined
GROUP BY rating
ORDER BY rating;