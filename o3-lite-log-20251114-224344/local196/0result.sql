WITH first_movie AS (   -- identify the rating of the very first film paid for by every customer
    SELECT
        p.customer_id,
        f.rating,
        MIN(p.payment_date) AS first_payment_date
    FROM payment  AS p
    JOIN rental   AS r ON r.rental_id   = p.rental_id
    JOIN inventory AS i ON i.inventory_id = r.inventory_id
    JOIN film      AS f ON f.film_id      = i.film_id
    GROUP BY p.customer_id
),
customer_spending AS (  -- total money each customer has ever spent
    SELECT
        customer_id,
        SUM(amount) AS total_spent
    FROM payment
    GROUP BY customer_id
),
customer_rentals AS (   -- total rentals each customer has ever made
    SELECT
        customer_id,
        COUNT(*) AS total_rentals
    FROM rental
    GROUP BY customer_id
),
customer_data AS (      -- merge everything and compute “subsequent rentals”
    SELECT
        fm.rating,
        cs.total_spent,
        (cr.total_rentals - 1) AS subsequent_rentals     -- rentals after the first one
    FROM first_movie       AS fm
    JOIN customer_spending AS cs ON cs.customer_id = fm.customer_id
    JOIN customer_rentals  AS cr ON cr.customer_id = fm.customer_id
)
SELECT
    rating,
    ROUND(AVG(total_spent),      4) AS avg_total_amount_spent_per_customer,
    ROUND(AVG(subsequent_rentals),4) AS avg_subsequent_rentals_per_customer
FROM customer_data
GROUP BY rating
ORDER BY rating;