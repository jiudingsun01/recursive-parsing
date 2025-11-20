WITH first_payment AS (
    /* 1.  Identify the first payment (earliest payment_date) per customer */
    SELECT
        p.customer_id,
        p.rental_id,
        ROW_NUMBER() OVER (
            PARTITION BY p.customer_id
            ORDER BY p.payment_date
        ) AS rn
    FROM payment AS p
),
customer_first_movie AS (
    /* 2.  Attach the film rating of that very first rental */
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
    /* 3.  Calculate each customer’s total amount paid and total rentals */
    SELECT
        c.customer_id,
        SUM(p.amount)                   AS total_amount,
        COUNT(DISTINCT r.rental_id)     AS total_rentals
    FROM customer AS c
    JOIN payment AS p ON p.customer_id = c.customer_id
    JOIN rental  AS r ON r.rental_id   = p.rental_id
    GROUP BY c.customer_id
),
customer_stats AS (
    /* 4.  Combine first–movie rating with overall customer statistics */
    SELECT
        cfm.rating,
        ct.total_amount,
        (ct.total_rentals - 1) AS subsequent_rentals
    FROM customer_first_movie AS cfm
    JOIN customer_totals     AS ct ON ct.customer_id = cfm.customer_id
)
SELECT
    rating,
    ROUND(AVG(total_amount),        4) AS average_total_amount,
    ROUND(AVG(subsequent_rentals),  4) AS average_subsequent_rentals
FROM customer_stats
GROUP BY rating
ORDER BY rating;