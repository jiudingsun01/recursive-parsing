WITH first_payment AS (
    /* rank each payment per customer by the earliest payment_date */
    SELECT
        payment_id,
        customer_id,
        rental_id,
        payment_date,
        ROW_NUMBER() OVER (PARTITION BY customer_id
                           ORDER BY payment_date, payment_id) AS rn
    FROM payment
),
first_movie AS (
    /* keep only the very first payment (thus first rental) per customer */
    SELECT
        fp.customer_id,
        fp.rental_id
    FROM first_payment fp
    WHERE fp.rn = 1
),
first_rating AS (
    /* obtain the film rating of that first rental */
    SELECT
        fm.customer_id,
        f.rating
    FROM first_movie  fm
    JOIN rental       r ON r.rental_id    = fm.rental_id
    JOIN inventory    i ON i.inventory_id = r.inventory_id
    JOIN film         f ON f.film_id      = i.film_id
),
customer_totals AS (
    /* total amount each customer has ever spent */
    SELECT
        customer_id,
        SUM(amount) AS total_spent
    FROM payment
    GROUP BY customer_id
),
customer_rentals AS (
    /* total number of rentals for every customer */
    SELECT
        customer_id,
        COUNT(*) AS total_rentals
    FROM rental
    GROUP BY customer_id
),
customer_summary AS (
    /* combine all customer-level metrics */
    SELECT
        fr.rating,
        fr.customer_id,
        ct.total_spent,
        COALESCE(cr.total_rentals,0) - 1 AS subsequent_rentals
    FROM first_rating     fr
    JOIN customer_totals  ct ON ct.customer_id = fr.customer_id
    LEFT JOIN customer_rentals cr ON cr.customer_id = fr.customer_id
)
SELECT
    rating,
    ROUND(AVG(total_spent),4)        AS avg_total_amount_per_customer,
    ROUND(AVG(subsequent_rentals),4) AS avg_subsequent_rentals
FROM customer_summary
GROUP BY rating
ORDER BY rating;