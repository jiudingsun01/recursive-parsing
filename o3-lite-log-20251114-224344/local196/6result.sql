WITH first_payment AS (
    /* 1. Order every payment per customer by date and keep the very first one */
    SELECT
        payment_id,
        customer_id,
        rental_id,
        payment_date,
        ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY payment_date, payment_id) AS rn
    FROM payment
),
customer_first_movie AS (
    /* 2. Pick only the earliest (rn = 1) payment per customer
          and trace it to the movie rating */
    SELECT
        fp.customer_id,
        f.rating
    FROM first_payment fp
    JOIN rental   r ON r.rental_id    = fp.rental_id
    JOIN inventory i ON i.inventory_id = r.inventory_id
    JOIN film      f ON f.film_id      = i.film_id
    WHERE fp.rn = 1
),
customer_totals AS (
    /* 3. Compute total spend and total rentals for every customer */
    SELECT
        customer_id,
        SUM(amount)               AS total_spent,
        COUNT(DISTINCT rental_id) AS total_rentals
    FROM payment
    GROUP BY customer_id
)
SELECT
    cf.rating                                                        AS rating,
    ROUND(AVG(ct.total_spent)           , 4) AS avg_total_amount_spent,
    ROUND(AVG(ct.total_rentals - 1)     , 4) AS avg_subsequent_rentals
FROM customer_first_movie cf
JOIN customer_totals      ct ON ct.customer_id = cf.customer_id
GROUP BY cf.rating
ORDER BY cf.rating;